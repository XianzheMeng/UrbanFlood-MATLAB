function [A,X]=routeAllocAudit(R,P,o)
%ROUTEALLOCAUDIT Check nominal and stressed capacities; no fictional admissions.
A=table;X=struct;
for caseName=["nominal","shortage","offline","full"]
    Q=R; S=R.city.shelters;
    switch caseName
        case "shortage", S.capacity=floor(S.capacity*o.shortageFactor);
        case "offline", S.open(o.shelterStress)=false;
        case "full", S.occupied(o.shelterStress)=S.capacity(o.shelterStress);
    end
    Q.city.shelters=S;
    for method=["nearest","greedy","flow"]
        [~,x,s]=routeReserve(Q,P,method);
        X.(caseName).(method)=x;
        row=table(caseName,method,sum(x,'all'),sum(s.overflow),sum(s.missing),s.sum_m,s.dualGap,...
            'VariableNames',{'scenario','method','requests','overbooked','unallocated','person_m','gap'});
        A=[A;row]; %#ok<AGROW>
    end
end
end
