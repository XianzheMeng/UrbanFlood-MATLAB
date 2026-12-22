function [T,Y]=verify_mpc_pairs(out)
%VERIFY_MPC_PAIRS Rebuild statistics from matched outcomes, by population seed.
root=fileparts(mfilename('fullpath'));old=path;restore=onCleanup(@()path(old));
for folder=["evacuation","people","hydrology"],addpath(fullfile(root,'src',folder));end
[R,c,o]=routeInputs(root);cfg=jsondecode(fileread(fullfile(root,'config','mpc.json')));
p=load(fullfile(out,'plan.mat'));seeds=p.plan.seeds;
assert(isequal(p.plan.config.ctrl,cfg) && isequal(seeds,cfg.firstSeed:cfg.lastSeed) && numel(seeds)==30);
names=["fixed","distance","risk","greedy","mpc"];Y=table;
fields=["arrived","unresolved","total_person_min","mean_min","p95_min","risk_pp","loadSD","waiting_min"];
X=zeros(30,numel(fields),5);
for i=1:30
    seed=seeds(i);file="seed_"+seed+".mat";a=load(fullfile(out,file));c.seed=seed;
    assert(a.seed==seed && isequal(a.P,spawnPeople(R,c)));
    b=load(fullfile(root,'reports','phase7',o.pairs,file));
    assert(isequaln(b.raw.fixed,a.raw.fixed) && isequaln(b.raw.dynamic,a.raw.risk));
    assert(a.audit.frames==120 && a.audit.attempts==600 && nnz(a.trace.valid)==a.audit.valid);
    [v,j]=min(a.trace.objective,[],2);assert(all(isfinite(v)) && isequal(j,a.trace.pick));
    for h=1:5
        arm=names(h);z=a.raw.(arm);N=height(a.P);
        assert(all(sum(z.counts,2)==N) && all(sum(z.occupancy,2)==z.counts(:,5)) && ...
            all(z.occupancy<=R.city.shelters.capacity','all') && numel(z.risk)==N);
        x=z.arrival_s; arrived=isfinite(x);mins=(x(arrived)-c.alarm_s)/60;
        assert(all(mins>=0) && nnz(arrived)==z.counts(end,5) && all(z.risk>=0));
        x(~arrived)=R.time_s(end);area=sum((x-c.alarm_s)/60);
        assert(abs(area-sum(N-z.counts(1+c.alarm_s/c.step_s:end-1,5))*c.step_s/60)<1e-6);
        X(i,:,h)=[nnz(arrived),N-nnz(arrived),area,mean(mins),quantile(mins,.95),...
            mean(z.risk),std(z.occupancy(end,:)'./R.city.shelters.capacity,1),sum(z.counts(:,4))*c.step_s/60];
        Y=[Y;[table(seed,arm),array2table(X(i,:,h),'VariableNames',fields)]]; %#ok<AGROW>
    end
end
for h=1:4
    names(end+1)="mpc-"+names(h);X(:,:,end+1)=X(:,:,5)-X(:,:,h); %#ok<AGROW>
end
T=table;
for j=1:numel(names)
    for h=1:numel(fields)
        x=X(:,h,j);q=quantile(x,[.05 .5 .95]);mu=mean(x);s=std(x);d=2.0452296421327*s/sqrt(30);
        T=[T;table(names(j),fields(h),30,mu,s,q(1),q(2),q(3),mu-d,mu+d,nnz(x>0),nnz(x<0),0,...
            'VariableNames',{'arm','metric','pairs','mean','sd','p05','median','p95','lo95','hi95','positive','negative','failed'})]; %#ok<AGROW>
    end
end
end
