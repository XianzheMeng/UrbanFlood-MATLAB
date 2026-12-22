function T=verify_people_pairs(out)
%VERIFY_PEOPLE_PAIRS Rebuild indicators from individual outcomes, not summary values.
plan=jsondecode(fileread(fullfile(out,'plan.json')));
a=readtable(fullfile(out,'observations.csv')); n=numel(plan.seeds);
assert(n==30 && height(a)==2*n && numel(unique(a.seed))==n);
fields=["arrived","unresolved","pct","mean_min","p95_min","risk_min","queue_person_min","peakTrapped"];
x=zeros(n,numel(fields),2);
for j=1:n
    b=load(fullfile(out,"seed_"+plan.seeds(j)+".mat"));assert(b.seed==plan.seeds(j));
    for k=1:2
        if k==1, R=b.raw.dynamic; else, R=b.raw.fixed; end
        s=a(a.seed==b.seed & a.dynamic==(k==1),:); N=numel(R.arrival_s);
        assert(height(s)==1 && all(sum(R.counts,2)==N) && all(sum(R.occupancy,2)==R.counts(:,5)));
        alarm=R.time_s(find(R.counts(:,2)>0,1));
        v=(R.arrival_s(isfinite(R.arrival_s))-alarm)/60;
        y=[numel(v),R.counts(end,8),100*numel(v)/N,mean(v),quantile(v,.95),...
            sum(R.risk),sum(R.counts(:,4))*plan.step_s/60,max(R.counts(:,6))];
        assert(all(abs(y-s{1,fields})<1e-6));
        x(j,:,k)=y;
    end
end
x(:,:,3)=x(:,:,1)-x(:,:,2);
groups=["dynamic","fixed","delta"]; T=table;
% Two-sided Student interval for 30 independent seed-level values, df=29.
crit=2.04522964213270;
for k=1:3
    for i=1:numel(fields)
        v=x(:,i,k); q=quantile(v,[.05 .5 .95]); mu=mean(v); sd=std(v); u=crit*sd/sqrt(n);
        row=table(groups(k),fields(i),n,mu,sd,q(1),q(2),q(3),mu-u,mu+u,nnz(v<0),nnz(v>0),0,...
            'VariableNames',{'group','metric','n','mean','sd','p05','median','p95','lower95','upper95','negative','positive','failed'});
        T=[T;row]; %#ok<AGROW>
    end
end
end
