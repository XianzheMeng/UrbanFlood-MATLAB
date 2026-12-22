function [T,D,out]=route_combination(base,out)
%ROUTE_COMBINATION Post hoc paired test: window + minimum cost allocation.
% Omit out to simulate. Supply the existing directory for a read-only replay.
root=fileparts(mfilename('fullpath'));old=path;reset=onCleanup(@()path(old));
addpath(fullfile(root,'src','evacuation'),fullfile(root,'src','people'),fullfile(root,'src','hydrology'));
[R,c,o]=routeInputs(root);
[~,Y]=verify_route_pairs(base);
build=nargin==1;
if build
    out=fullfile(root,'reports','phase8',['C08_' char(datetime('now','Format','yyyyMMdd_HHmmss_SSS'))]);
    [ok,msg,flag]=mkdir(out);assert(ok&&isempty(flag),'Combo:Folder','%s',msg);
    copyfile(fullfile(base,'plan.json'),fullfile(out,'parent.json'));
    disp(out)
end
assert(strcmp(shaRain(fullfile(base,'plan.json')),shaRain(fullfile(out,'parent.json'))));
D=table;
for seed=unique(Y.seed)'
    file=fullfile(out,"combo_"+seed+".mat");
    if build
        c.seed=seed; P=spawnPeople(R,c);
        Z=routeCase(R,P,c,o,"window","flow");
        z=struct('id',Z.P.id,'dest',Z.P.destinationShelter,'arrival',Z.P.arrivalTime_s,...
            'counts',Z.counts,'occupied',Z.occupancy,'risk',Z.P.accumulatedRisk,'seed',seed);
        save(file,'z','-v7');
    end
    a=load(file);z=a.z;N=sum(R.city.buildings.persons);
    assert(z.seed==seed && isequal(z.id,(1:N)') && all(sum(z.counts,2)==N));
    ok=isfinite(z.arrival); v=(z.arrival(ok)-c.alarm_s)/60;
    assert(all(v>=0) && nnz(ok)==z.counts(end,5) && all(sum(z.occupied,2)==z.counts(:,5)));
    assert(all(accumarray(z.dest,1)<=R.city.shelters.capacity) && ...
        isequal(accumarray(z.dest(ok),1)',z.occupied(end,:)) && all(z.occupied<=R.city.shelters.capacity','all'));
    b=load(fullfile(base,"seed_"+seed+".mat")); assert(isequal(z.dest,b.raw.flow.dest));
    a0=b.raw.window.arrival_s; common=ok & isfinite(a0);
    D=[D;table(seed,nnz(ok),mean(v),quantile(v,.95),mean(z.risk),nnz(ok & ~isfinite(a0)),...
        nnz(~ok & isfinite(a0)),mean(z.arrival(common)-a0(common))/60,...
        'VariableNames',{'seed','arrived','mean_min','p95_min','riskPerPerson','gain','loss','matched_min'})]; %#ok<AGROW>
    if build, fprintf('seed %d, arrivals %d\n',seed,nnz(ok));end
end
assert(height(D)==30); T=table;
for ref=["none","window","fixed","dynamic","flow"]
    q=Y(Y.arm==ref,:);
    for metric=["arrived","mean_min","p95_min","riskPerPerson"]
        x=D.(metric);
        if ref~="none"
            assert(isequal(D.seed,q.seed));x=x-q.(metric);
            if metric=="arrived" && ref=="window",assert(isequal(x,D.gain-D.loss));end
        end
        mu=mean(x);h=std(x)*2.04522964213270/sqrt(numel(x));
        T=[T;table(ref,metric,mu,mu-h,mu+h,nnz(x>0),nnz(x<0),...
            'VariableNames',{'reference','metric','mean','lo95','hi95','positive','negative'})]; %#ok<AGROW>
    end
end
if build
    writetable(T,fullfile(out,'effects.csv'));writetable(D,fullfile(out,'observations.csv'));
end
end
