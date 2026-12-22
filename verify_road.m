function [A,M,E]=verify_road(out)
%VERIFY_ROAD Replay rules from saved scalar fields, independently of stateStep.
root=fileparts(mfilename('fullpath')); old=path; cleanup=onCleanup(@()path(old));
addpath(fullfile(root,'src','roads'),fullfile(root,'src','hydrology'));
meta=jsondecode(fileread(fullfile(out,'run.json')));
assert(strcmp(meta.dataHash,shaRain(fullfile(out,'road.mat'))) && ...
    strcmp(meta.configHash,shaRain(fullfile(out,'road.json'))),'Road:Hash','Changed run.');
file=load(fullfile(out,'road.mat'),'R'); R=file.R; c=R.cfg;
assert(isequaln(c,jsondecode(fileread(fullfile(out,'road.json')))));
B=R.stateCode; D=R.depth_m; V=R.speed_mps; r=R.roads; t=R.time_s;
assert(isequal(size(B),[121 42]) && all(diff(t)==60) && t(1)==0 && t(end)==7200);
assert(all(isfinite(D) & D>=0 & D<=R.maxDepth_m+eps & isfinite(V) & V>=0,'all'));
assert(all(R.meanDepth_m>=0 & R.meanDepth_m<=R.maxDepth_m+eps,'all'));
new=1+(D>=c.depth_m(1))+(D>=c.depth_m(2))+(D>=c.depth_m(3));
new=max(new,1+2*(V>=c.speed_mps(1))+(V>=c.speed_mps(2)));
prev=ones(1,width(B)); last=zeros(1,width(B)); keep=false(size(B));
for k=1:numel(t)
    target=new(k,:); idx=max(1,prev-1);
    relax=t(k)-last>=c.minHold_s & D(k,:)<=reshape(c.releaseDepth_m(idx),1,[]) & ...
        V(k,:)<=reshape(c.releaseSpeed_mps(idx),1,[]);
    want=max(prev,target)-double(target<prev & relax);
    if c.holdOnRise
        lock=t(k)-last<c.minHold_s; want(lock)=prev(lock);
    end
    assert(isequal(want,B(k,:)),'Road:State','Wrong state at %d s.',t(k));
    keep(k,:)=want~=prev; last(keep(k,:))=t(k); prev=want;
    for mode=["walk","car"]
        G=roadGraph(R,k,mode);
        if mode=="walk", tau=R.travel_s(k,:); else, tau=R.carTravel_s(k,:); end
        assert(isequal(sort(G.Edges.edgeID),sort(r.edgeID(isfinite(tau)))) && ...
            all(isfinite(G.Edges.Weight) & G.Edges.Weight>0));
    end
end
assert(all(ismember(B,1:4),'all'));
factor=c.walkFactor.*c.widthFactor;
assert(all(diff(factor)<=0) && all(abs(R.capacity_ppm-factor(B).*r.capacity_persons_per_min')<1e-9,'all'));
assert(isequal(B==4,R.capacity_ppm==0,isinf(R.travel_s)) && all(R.car_kmh(B==4)==0));
for mode=["walk","car"]
    if mode=="walk", tau=R.travel_s; vel=R.walk_mps; else, tau=R.carTravel_s; vel=R.car_kmh/3.6; end
    err=tau.*vel-r.length_m'; assert(isequal(isinf(tau),vel==0) && all(abs(err(vel>0))<1e-8));
end
P=R.probe; pos=P.slots>0;
assert(isequal(P.slots,floor(R.capacity_ppm(1:end-1,:))) && ...
    isequal(cumsum(P.arrivals-P.served),P.queue) && all(P.queue>=0,'all') && ...
    isequal(P.served,min(P.slots,P.demand)) && isequal(P.demand,P.queue+P.served));
assert(isequal(isnan(P.ratio),~pos) && all(P.ratio(pos)==P.demand(pos)./P.slots(pos)));
closedMinutes=sum(double(B(1:end-1,:)==4).*diff(t),1)'/60;
A=table(r.edgeID,max(D)',max(R.maxDepth_m)',max(V)',min(R.capacity_ppm)',...
    closedMinutes,R.stateNames(B(end,:)),...
    'VariableNames',{'edgeID','peakP90_m','peakLocal_m','peakSpeed_mps','minCapacity_ppm','closed_min','finalState'});
m=R.mapIndex;
M=table(r.edgeID,r.length_m,R.stateNames(B(m,:)),D(m,:)',V(m,:)',R.capacity_ppm(m,:)',R.travel_s(m,:)',...
    'VariableNames',{'edgeID','length_m','state','p90_m','speed_mps','capacity_ppm','travel_s'});
[k,i]=find(keep);
prior=[ones(1,width(B)); B(1:end-1,:)]; q=sub2ind(size(B),k,i);
E=table(t(k),r.edgeID(i),R.stateNames(prior(q)),R.stateNames(B(q)),R.reasons(q),D(q),V(q),...
    'VariableNames',{'time_s','edgeID','before','after','cause','p90_m','speed_mps'});
E=sortrows(E,{'time_s','edgeID'});
fprintf('Verified %d road samples, %d graph snapshots, %d transitions, %d queue intervals.\n',...
    numel(B),2*numel(t),height(E),numel(P.queue));
end

