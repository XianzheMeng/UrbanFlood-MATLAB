function B=decisionBranch(D,i)
%DECISIONBRANCH Internal simulation controller. Recheck the archived plan.
% No physical device or write to the parent. Only one new minute is allowed.
k=D.k;M=D.base;j=D.j;E=double(M.candidateEdge(:,i,k));V=double(M.candidateNext(:,i,k));
[valid,why]=checkPlan(D.R,k,E,V,M.mass(:,k),M.occupied(:,k));
assert(valid,'Decision:Rejected','%s',why);
policy=rmfield(D.L,'opt');policy.edge(:,k)=E;policy.next(:,k)=V;
% Truncate at the endpoint. simPeople recodes unfinished people there.
% Use only arrivals and exposure there, never its terminal state counts.
R=D.R;R.time_s=R.time_s(1:k+1);
Z=simPeople(R,D.Z.P,D.c,policy,true);
for key=["node","edge","position","state","queue"]
    assert(isequal(Z.history.(key)(:,1:j-1),D.Z.history.(key)(:,1:j-1)));
end
assert(isequal(Z.occupancy(j,:),D.Z.occupancy(j,:)) && Z.totalRisk(j)==D.Z.totalRisk(j));
B=struct('plan',M.names(i),'from_s',Z.time_s(j),'to_s',Z.time_s(end),...
    'newArrivals',Z.counts(end,5)-Z.counts(j,5),'riskIncrement_weightedPersonMin',Z.totalRisk(end)-Z.totalRisk(j),...
    'entries',sum(Z.admitted(j:end,:),'all'),'commonPrefixSteps',j-1);
end

