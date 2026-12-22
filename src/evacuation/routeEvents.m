function C=routeEvents(R,Z,L)
%ROUTEEVENTS Separate administrative closure, forecast exclusions and repricing.
C=Z.changes; n=height(C); cur=C.newPlan; old=C.oldPlan;
edge=max(1,C.oldEdge);
ix=sub2ind(size(R.stateCode),cur,edge); iy=sub2ind(size(R.stateCode),old,edge);
new=sub2ind(size(R.stateCode),cur,max(1,C.newEdge));
sink=Z.P.destinationShelter(C.id); q=1+C.time_s/Z.step_s;
full=Z.occupancy(sub2ind(size(Z.occupancy),q,sink))>=R.city.shelters.capacity(sink);
weights=L.weight'; wait=L.wait'; f=false(n,9); f(:,1)=R.stateCode(ix)==4 & C.oldEdge>0;
f(:,2)=R.stateCode(ix)>R.stateCode(iy) & ~f(:,1) & C.oldEdge>0;
f(:,3)=full;f(:,4)=~R.city.shelters.open(sink);
f(:,8)=~f(:,1) & C.oldEdge>0 & isinf(weights(ix));
f(:,9)=(C.oldEdge>0 & wait(ix)~=wait(iy)) | (C.newEdge>0 & wait(new)>0);
[~,C.signals]=routeTriggers(f);
C.signals(C.signals=="clock")="frame_cost";
C.reason(f(:,8) & C.newEdge>0)="forecast";
C.reason(f(:,9) & C.reason=="cost")="queue_or_cost";
C.reason(C.newEdge==0)="no_admissible_path";
C.actualDisconnected=false(n,1);
for k=unique(cur(C.newEdge==0))'
    z=find(cur==k & C.newEdge==0);
    good=R.stateCode(k,:)~=4;
    G=graph(L.ends(good,1),L.ends(good,2),ones(nnz(good),1),L.n);
    group=conncomp(G);
    C.actualDisconnected(z)=group(C.node(z))~=group(R.city.shelters.node(sink(z)));
end
C.reason(C.actualDisconnected)="disconnected";
end


