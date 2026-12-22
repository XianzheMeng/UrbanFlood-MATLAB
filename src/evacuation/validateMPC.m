function V=validateMPC(R,L,Z)
%VALIDATEMPC Recompute candidate validity and reconcile actions with entries.
K=numel(R.time_s)-1; D=L.mpc; valid=false(size(D.valid)); S=R.city.shelters;
assert(size(valid,1)==K && all(sum(D.mass,1)+sum(D.occupied,1)==height(Z.P)));
for k=1:K
    for j=1:size(valid,2)
        e=double(D.candidateEdge(:,j,k));v=double(D.candidateNext(:,j,k));
        [valid(k,j),why]=checkPlan(R,k,e,v,D.mass(:,k),D.occupied(:,k));
        assert(why==D.reason(k,j) && valid(k,j)==isfinite(D.objective(k,j)));
    end
    [score,p]=min(D.objective(k,:));
    assert(p==D.pick(k) && score==D.score(k) && valid(k,p));
    assert(isequal(L.edge(:,k),double(D.candidateEdge(:,p,k))) && ...
        isequal(L.next(:,k),double(D.candidateNext(:,p,k))));
end
assert(isequal(valid,D.valid) && all(sum(Z.counts,2)==height(Z.P)));
assert(all(Z.occupancy<=S.capacity','all') && all(Z.admitted<=Z.slots,'all'));
J=Z.entries;key=J.fromNode+L.n*(Z.P.destinationShelter(J.id)-1);
at=sub2ind(size(L.edge),key,J.planID);
assert(all(J.planID==floor(J.time_s/60)+1) && isequal(L.edge(at),J.edgeID) && isequal(L.next(at),J.toNode));
assert(all(R.stateCode(sub2ind(size(R.stateCode),J.planID,J.edgeID))~=4));
V=table(K,numel(valid),nnz(valid),nnz(~valid),height(J),nnz(diff(D.pick)),...
    'VariableNames',{'frames','attempts','valid','rejected','entries','switches'});
end
