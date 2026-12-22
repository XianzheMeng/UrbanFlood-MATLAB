function [T,Y]=verify_route_pairs(out)
%VERIFY_ROUTE_PAIRS Independent aggregation from all 30 sets of individual records.
root=fileparts(mfilename('fullpath'));old=path;reset=onCleanup(@()path(old));
addpath(fullfile(root,'src','evacuation'),fullfile(root,'src','people'),fullfile(root,'src','hydrology'));
[R,c,o]=routeInputs(root);
plan=jsondecode(fileread(fullfile(out,'plan.json')));
src=fullfile(root,'reports','phase7',plan.parent);
assert(strcmp(plan.configHash,shaRain(fullfile(out,'route.json'))) && ...
    strcmp(plan.controlHash,shaRain(fullfile(src,'observations.csv'))));
names=["fixed","dynamic","window","progressive","flow"];
n=numel(plan.seeds);assert(n==30 && numel(unique(plan.seeds))==n);
Y=table; fields=["arrived","pct","mean_min","p95_min","riskPerPerson","wait_person_min","peakBlocked"];
X=zeros(n,numel(fields),numel(names));
for i=1:n
    seed=plan.seeds(i); name="seed_"+seed+".mat";
    prev=load(fullfile(src,name)); now=load(fullfile(out,name));
    assert(seed==prev.seed && seed==now.seed);
    for j=1:numel(names)
        arm=names(j);
        if j<=2,z=prev.raw.(arm);else,z=now.raw.(arm);end
        a=z.arrival_s; N=numel(a);
        assert(N==sum(R.city.buildings.persons) && all(sum(z.counts,2)==N) && ...
            all(z.occupancy<=R.city.shelters.capacity','all') && all(sum(z.occupancy,2)==z.counts(:,5)));
        if j>2
            assert(isequal(z.id,(1:N)') && all(accumarray(z.dest,1)<=R.city.shelters.capacity));
            assert(isequal(accumarray(z.dest(isfinite(a)),1)',z.occupancy(end,:)));
        end
        v=(a(isfinite(a))-c.alarm_s)/60;
        assert(numel(v)==z.counts(end,5) && all(v>=0));
        y=[numel(v),100*numel(v)/N,mean(v),quantile(v,.95),mean(z.risk),sum(z.counts(:,4))*c.step_s/60,max(z.counts(:,6))];
        X(i,:,j)=y;
        Y=[Y;[table(seed,arm),array2table(y,'VariableNames',fields)]]; %#ok<AGROW>
    end
end
pairs=[3 2;4 2;5 4;5 1;5 2;4 3];
for i=1:height(pairs)
    a=pairs(i,1);b=pairs(i,2);
    X(:,:,end+1)=X(:,:,a)-X(:,:,b); names(end+1)=names(a)+"-"+names(b); %#ok<AGROW>
end
T=table;
for j=1:numel(names)
    for h=1:numel(fields)
        x=X(:,h,j); q=quantile(x,[.05 .5 .95]); mu=mean(x); s=std(x); u=2.04522964213270*s/sqrt(n);
        T=[T;table(names(j),fields(h),n,mu,s,q(1),q(2),q(3),mu-u,mu+u,nnz(x>0),nnz(x<0),0,...
            'VariableNames',{'arm','metric','pairs','mean','sd','p05','median','p95','lower95','upper95','positive','negative','failed'})]; %#ok<AGROW>
    end
end
end
