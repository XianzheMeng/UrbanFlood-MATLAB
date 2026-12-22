function analyseTracks
%ANALYSETRACKS Verify matched people, reproduce the prior totals and attribute time.
home=fileparts(fileparts(mfilename('fullpath')));d=fullfile(home,'data');
getrun=@(id,mm,s)load(fullfile(d,sprintf('H%d_%d_%d.mat',id,mm,s)));
ref=@(n)readtable(fullfile(fileparts(home),'paper','data',n+".csv"),'TextType','string');
names=["prepare" "access" "walk" "queue" "nodeBlock" "edgeBlock"];
% Same individuals at five thresholds, for all three hydraulic archives.
checks=table;gates=table;
for mm=[245 249 250 251 255]
    a=getrun(2,mm,24107);b=getrun(4,mm,24107);x=getrun(12,mm,24107);
    assert(isequal(a.P,b.P,x.P));
    checks=[checks;struct2table(a.D);struct2table(b.D);struct2table(x.D)]; %#ok<AGROW>
    gain=~isfinite(b.Y.arrival)&isfinite(x.Y.arrival);
    loss=isfinite(b.Y.arrival)&~isfinite(x.Y.arrival);
    assert(nnz(gain)-nnz(loss)==x.D.arrived-b.D.arrived);
    vals=[mm a.D.arrived b.D.arrived x.D.arrived a.D.arrived-b.D.arrived ...
        b.D.edge25 x.D.edge25 nnz(gain) nnz(loss) nnz(gain&b.Y.last==25) ...
        x.D.arrived-b.D.arrived x.D.risk-b.D.risk];
    row=array2table(vals,'VariableNames',{'mm','uniform','moving','off','extraUnfinished',...
        'base25','off25','gained','lost','gainedFrom25','netGain','riskChange'});
    gates=[gates;row]; %#ok<AGROW>
    if mm==250
        assert(isequal(vals(2:4),[10893 10766 10778]));
        [~,~,~,m]=difference(a.Y,b.Y);
        writetable(array2table([(1:8)' m],'VariableNames',["uniformState","moving"+(1:8)]),fullfile(d,'cross45.csv'));
        A=a.Y;B=b.Y;
        who=find((A.at45==4 & B.at45==6) | (A.at45==5 & B.at45==6) | gain);
        people=a.P(who,{'id','buildingID','originNode','destinationShelter'});
        people.uniform45=A.at45(who);people.moving45=B.at45(who);
        people.movingEdge45=B.edge45(who);people.uniformArrival=A.arrival(who);
        people.movingArrival=B.arrival(who);people.offArrival=x.Y.arrival(who);
        writetable(people,fullfile(d,'examples.csv'));
        % Change points compress the ten-second timeline without losing states.
        writeChanges(A,B,x.Y,who,d);
    end
end
writetable(checks,fullfile(d,'runs.csv'));writetable(gates,fullfile(d,'threshold.csv'));
fprintf('Completed threshold tests.\n');disp(gates);
p=ref("paired");p=sortrows(p(p.arm=="mpc",:),'seed');
q=ref("pairs2");q=sortrows(q(q.seed~=24107,:),'seed');
assert(isequal(p.seed,q.seed,(24108:24137)'));
delta=[];ua=[];ma=[];perEdge=zeros(30,42);cross=zeros(8,8,30);dt=zeros(660,8,30);
for j=1:30
    seed=p.seed(j);a=getrun(2,250,seed);b=getrun(4,250,seed);
    assert(isequal(a.P,b.P));assert(height(a.P)==10925);
    verify(a.D,[q.arrived(j) q.restricted_min(j)*10925 q.queue_person_min(j) q.risk_pp(j)]);
    verify(b.D,[p.arrived(j) p.total_person_min(j) p.waiting_min(j) p.risk_pp(j)]);
    [u,v,extra,cross(:,:,j)]=difference(a.Y,b.Y);
    ua(j,:)=u;ma(j,:)=v;delta(j,:)=[v-u extra]; %#ok<AGROW>
    perEdge(j,:)=(b.Y.blockPerEdge-a.Y.blockPerEdge)'/6;
    dt(:,:,j)=b.Y.profile-a.Y.profile;
end
vars=[names "missedOnlyMoving" "missedOnlyUniform" "missedBoth" "finishedBoth" ...
    "queue45ToBlock45" "queueBeforeBlockMoving" "queueBeforeBlockUniform" ...
    "extraUnfinished" "total" "blockTotal" "anyBlockMoving" "anyBlockUniform" ...
    "waitLessBlockMore" "waitLess" "missedOnlyMovingBlocked" "missedOnlyMovingEdge" ...
    "missedOnlyMovingQueueBeforeBlock" "queueLessTimeSaved" "queueMoreTimeAdded"];
assert(all(abs(sum(perEdge,2)-delta(:,6))<1e-6));
S=array2table([p.seed delta],'VariableNames',["seed" vars]);
assert(all(abs(sum(delta(:,1:6),2)-S.total)<1e-6));
prior=ref("differences");assert(isequal(prior.seed,S.seed));
assert(max(abs(prior.moving_uniform_restricted*10925-S.total))<1e-5);
assert(max(abs(prior.moving_uniform_waiting-S.queue))<1e-6);
assert(isequal(prior.moving_uniform_unfinished,S.extraUnfinished));
assert(all(abs(sum(dt(:,6,:),1)/6-reshape(S.blockTotal,1,1,[]))<1e-5,'all'));
writetable(S,fullfile(d,'paired_states.csv'));
summary=stats(vars,delta);summary.uniform=[mean(ua)';nan(height(summary)-6,1)];summary.moving=[mean(ma)';nan(height(summary)-6,1)];

writetable(summary,fullfile(d,'state_effects.csv'));
writetable(stats("road"+(1:42),perEdge),fullfile(d,'edge_effects.csv'));
writetable(array2table([(1:8)' mean(cross,3)],'VariableNames',["uniformState","moving"+(1:8)]),fullfile(d,'mean_cross45.csv'));
writetable(array2table([(600:10:7190)' mean(dt,3)],'VariableNames',["sec" "state"+(1:8)]),fullfile(d,'mean_profile_delta.csv'));
disp(summary);
end

function verify(D,values)
assert(max(abs([D.arrived D.total D.wait D.risk]-values))<1e-5);
end
function [u,v,w,m]=difference(A,B)
u=sum(double(A.bins),1)/6;v=sum(double(B.bins),1)/6;
i=isfinite(A.arrival);j=isfinite(B.arrival);lost=i&~j;
m=accumarray([double(A.at45) double(B.at45)],1,[8 8]);
ab=sum(double(A.bins(:,5:6)),2);bb=sum(double(B.bins(:,5:6)),2);
dq=(double(B.bins(:,4))-double(A.bins(:,4)))/6;
w=[nnz(lost) nnz(~i&j) nnz(~i&~j) nnz(i&j) m(4,6) ...
    nnz(B.queueToBlock) nnz(A.queueToBlock) nnz(i)-nnz(j) sum(v-u) ...
    sum(v(5:6)-u(5:6)) nnz(bb>0) nnz(ab>0) nnz(dq<0 & bb>ab) nnz(dq<0) ...
    nnz(lost & bb>0) nnz(lost & B.bins(:,6)>0) nnz(lost & B.queueToBlock) ...
    -sum(min(dq,0)) sum(max(dq,0))];
assert(sum(w(1:4))==10925);
end
function S=stats(names,x)
mu=mean(x,1)';se=std(x,0,1)'/sqrt(size(x,1));hw=2.045229642*se;
S=table(names(:),mu,mu-hw,mu+hw,sum(x>0,1)',sum(x<0,1)',...
    'VariableNames',{'measure','estimate','lo95','hi95','positive','negative'});
end
function writeChanges(A,B,X,who,d)
rows=cell(3,1);ids=[2 4 12];
for k=1:3
    if k==1,y=A;elseif k==2,y=B;else,y=X;end
    st=y.state(who,:);ed=y.edge(who,:);nd=y.node(who,:);
    mask=[true(numel(who),1) diff(double(st),1,2)~=0|diff(double(ed),1,2)~=0|diff(double(nd),1,2)~=0];
    [r,c]=find(mask);
    rows{k}=[ids(k)*ones(size(r)) who(r) 600+(c-1)*10 double(st(mask)) double(ed(mask)) double(nd(mask))];
end
T=array2table(sortrows(vertcat(rows{:}),[2 1 3]),'VariableNames',{'scenario','id','start_s','state','edge','node'});
writetable(T,fullfile(d,'example_events.csv'));
end

