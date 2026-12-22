function trackStudy(seeds,levels,ids)
%TRACKSTUDY Re-run the offline hydraulic archive through the road and MPC layers.
% Each file is one independent run. Reuse completed output only for this design.
if nargin==0
    trackStudy(24107,[250 249 251 245 255],[2 4 12]);
    trackStudy(24108:24137,250,[2 4]);return
end
home=fileparts(fileparts(mfilename('fullpath'))); root=fileparts(home);
addpath(genpath(fullfile(root,'src')),fullfile(root,'paper','code'));
B=studyInputs(root);c=B.person;o=B.opt;
folder=fullfile(home,'data');if ~isfolder(folder),mkdir(folder);end
for mm=levels
    for id=ids
        a=load(fullfile(root,'paper','data',"H"+id+".mat"),'R');
        R=reclassify(a.R,mm);
        if id==2,o.ctrl.scenario='S02';else,o.ctrl.scenario='S04';end
        for seed=seeds
            file=fullfile(folder,sprintf('H%d_%d_%d.mat',id,mm,seed));
            if isfile(file),continue;end
            timer=tic;c.seed=seed;P=spawnPeople(R,c);
            [D,Y]=simulate(R,P,c,o);
            D.seed=seed;D.id=id;D.mm=mm;D.changed=nnz(R.stateCode~=a.R.stateCode);
            D.edge25=R.stateCode(46,25);D.closedMin=nnz(R.stateCode(1:end-1,:)==4);
            % Save integer counts (10 s bins) for every individual, not just means.
            tmp=[file '.partial.mat'];save(tmp,'D','Y','P');movefile(tmp,file);
            fprintf('H%d %d mm seed %d arrived %d time %.1f s\n',id,mm,seed,D.arrived,toc(timer));
        end
    end
end
end

function R=reclassify(base,mm)
R=base;R.cfg.depth_m(3)=mm/1000;c=R.cfg;
g=roadTimeline(R.time_s,R.depth_m,R.speed_mps,c);
R.stateCode=g;R.walk_mps=c.walkFactor(g).*R.roads.freeSpeed_mps';
R.capacity_ppm=R.roads.capacity_persons_per_min'.*c.walkFactor(g).*c.widthFactor(g);
if mm==250
    assert(isequal(R.stateCode,base.stateCode)&&isequal(R.walk_mps,base.walk_mps)&&isequal(R.capacity_ppm,base.capacity_ppm));
end
end

function [D,Y]=simulate(R,P,c,o)
L=routeInit(R,o,"mpc"); Z=simPeople(R,P,c,L,true);
assert(c.step_s==10 && c.alarm_s==600 && Z.time_s(end)==7200 && isempty(c.rescueID));
assert(all(Z.admitted<=Z.slots,'all')&&all(sum(Z.counts,2)==height(P)));
% At a left endpoint the recorded state applies until t+10 s. No terminal bin.
ii=find(Z.time_s>=c.alarm_s & Z.time_s<7200);
st=Z.history.state(:,ii);ed=Z.history.edge(:,ii);
count=@(x)sum(x,2);
Y.bins=uint16([count(st==2),count(st==3 & ed==0),count(st==3 & ed~=0),...
    count(st==4),count(st==6 & ed==0),count(st==6 & ed~=0)]);
Y.arrival=Z.P.arrivalTime_s; t=Y.arrival;t(~isfinite(t))=7200;
assert(all(sum(double(Y.bins),2)*c.step_s==t-c.alarm_s));
assert(sum(double(Y.bins(:,4)))==sum(Z.counts(:,4)));
assert(sum(double(Y.bins(:,5:6)),'all')==sum(Z.counts(:,6)));
% Spatial attribution: on-road immobilisation, plus node blockage separately.
e=double(ed(st==6 & ed>0));Y.blockPerEdge=accumarray(e,1,[height(R.roads),1]);
Y.at45=st(:,Z.time_s(ii)==2700);Y.edge45=ed(:,Z.time_s(ii)==2700);
Y.last=ed(:,end);Y.lastState=st(:,end);Y.exposure=Z.P.accumulatedRisk;
Y.queueToBlock=count(st(:,1:end-1)==4 & st(:,2:end)==6)>0;
Y.profile=Z.counts(61:end-1,:);
if c.seed==24107
    Y.state=st;Y.edge=ed;Y.node=Z.history.node(:,ii);
end
D=struct('arrived',nnz(isfinite(Y.arrival)),'total',sum(t-600)/60,...
    'risk',sum(Y.exposure)/height(P),'wait',sum(double(Y.bins(:,4)))/6);
end
