function V=verify_route(out)
%VERIFY_ROUTE Independent population audit and replay of the online weight log.
root=fileparts(mfilename('fullpath'));old=path;reset=onCleanup(@()path(old));
addpath(fullfile(root,'src','evacuation'),fullfile(root,'src','people'),fullfile(root,'src','hydrology'));
m=jsondecode(fileread(fullfile(out,'run.json')));
assert(strcmp(m.routeHash,shaRain(fullfile(out,'route.mat'))) && ...
    strcmp(m.compareHash,shaRain(fullfile(out,'compare.mat'))) && strcmp(m.configHash,shaRain(fullfile(out,'route.json'))));
a=load(fullfile(out,'route.mat')); b=load(fullfile(out,'compare.mat')); [R,c,o,P]=routeInputs(root);
Z=a.Z; L=a.L; assert(isequaln(c,a.c) && isequaln(o,a.o));
V=agentAudit(Z,R,c);
for k=1:numel(R.time_s)-1
    queue=zeros(1,height(R.roads)); if k>1,queue=Z.queue((k-1)*60/c.step_s,:);end
    w=routeForecast(R,c,o,k,queue); expected=w.safe+o.queueWeight*w.wait; expected(w.strict)=Inf;
    assert(isequaln(expected,L.weight(:,k)) && isequal(w.limit,L.limit(:,k)));
end
J=Z.entries; key=J.fromNode+L.n*(Z.P.destinationShelter(J.id)-1);
assert(isequal(J.edgeID,L.edge(sub2ind(size(L.edge),key,J.planID))));
assert(all(isfinite(L.weight(sub2ind(size(L.weight),J.edgeID,J.planID)))));
E=routeEvents(R,Z,L); savedEvents=readtable(fullfile(out,'replans.csv'),'TextType','string');
assert(isequal(E.id,savedEvents.id) && isequal(E.time_s,savedEvents.time_s) && ...
    isequal(E.reason,savedEvents.reason) && isequal(E.signals,savedEvents.signals));
assert(isequal(E.oldEdge,savedEvents.oldEdge) && isequal(E.newEdge,savedEvents.newEdge));
Q=routeProof(R,L); saved=readtable(fullfile(out,'proof.csv'));
assert(height(saved)==height(Q) && all(saved.reachable==Q.reachable) && ...
    all(saved.aStarExpanded==Q.aStarExpanded & saved.dijkstraExpanded==Q.dijkstraExpanded));
for k=1:height(b.T)
    t=b.T(k,:); z=b.data.(t.tag);
    assert(all(sum(z.counts,2)==height(P)) && all(sum(z.occupancy,2)==z.counts(:,5)) ...
        && all(z.occupancy<=R.city.shelters.capacity','all') && nnz(isfinite(z.arrival))==t.arrived ...
        && abs(sum(z.risk)-t.risk_min)<1e-6 && all(diff(z.totalRisk)>=-1e-8));
end
[allocation,X]=routeAllocAudit(R,P,o);
assert(isequaln(X,a.X) && isequaln(allocation,b.allocation));
fprintf('PASS %d policies, %d searches, %d checked entries, %d tests.\n',height(b.T),height(Q),height(J),m.tests);
end

