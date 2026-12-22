function [L,report]=routeMPC(L,R,c,o,k,queue)
%ROUTEMPC Optimize over five feedback trees under one common rollout.
timer=tic; a=o.ctrl; n=L.n; S=R.city.shelters; H=height(S);
W=routeForecast(R,c,o,k,queue); F=predictMPC(R,c,a,k,L.rain);
safe=W.travel+a.riskMultiplier*W.risk;
full=safe+a.queueMultiplier*W.wait;
U=[L.length/c.reference_mps,safe,full,full,full];
U(W.forbid,4)=Inf;U(W.strict,5)=Inf;
U(W.closed | R.capacity_ppm(k,:)'<1,:)=Inf;
names=L.mpc.names;K=numel(names);E=zeros(n*H,K);V=E;C=inf(size(E));
weights=a.weights(:);weights(4)=weights(4)*a.riskMultiplier;weights(8)=weights(8)*a.queueMultiplier;
for j=1:K
    for s=1:H
        if ~S.open(s) || S.safety(s)=="UNSAFE",continue;end
        ix=(1:n)+(s-1)*n;
        tree=routeSearch(L.xy,L.ends,U(:,j),S.node(s),0,"dijkstra");
        E(ix,j)=tree.via;V(ix,j)=tree.prev;C(ix,j)=tree.dist;
    end
    [valid,why]=checkPlan(R,k,E(:,j),V(:,j),L.demand,L.present);
    L.mpc.feasible(k,j)=nnz(isfinite(C(:,j)));L.mpc.valid(k,j)=valid;L.mpc.reason(k,j)=why;
    if ~valid, continue;end
    match=find(all(E(:,1:j-1)==E(:,j),1),1);
    if isempty(match)
        [x,y]=rollMPC(L,F,W,E(:,j),V(:,j),R,k);
    else
        x=reshape(L.mpc.metrics(k,match,:),1,[]);y=L.mpc.arrivals(k,match);
    end
    L.mpc.metrics(k,j,:)=x;L.mpc.arrivals(k,j)=y;
    L.mpc.objective(k,j)=(x./a.scales(:)')*weights;
end
[score,pick]=min(L.mpc.objective(k,:));
assert(isfinite(score),'MPC:NoPlan','No valid policy. Stop before dispatch.');
L.edge(:,k)=E(:,pick);L.next(:,k)=V(:,pick);L.cost(:,k)=C(:,pick);
L.weight(:,k)=U(:,pick);L.limit(:,k)=W.limit;L.wait(:,k)=W.wait;L.block(:,k)=isinf(U(:,pick));
L.mpc.pick(k)=pick;L.mpc.selected(k)=names(pick);L.mpc.score(k)=score;
L.mpc.mass(:,k)=L.demand;L.mpc.delay(:,k)=L.lag;L.mpc.occupied(:,k)=L.present;
L.mpc.candidateEdge(:,:,k)=E;L.mpc.candidateNext(:,:,k)=V;
L.mpc.rain(k,:)=F.rain(2:end);L.mpc.depth(k,:)=mean(F.h(:,2:end),1);
L.mpc.closed(k,:)=sum(F.closed(:,2:end),1);L.elapsed_s(k)=toc(timer);
if nargout>1
    report=table(names',L.mpc.objective(k,:)',L.mpc.valid(k,:)',L.mpc.reason(k,:)',...
        'VariableNames',{'candidate','score','valid','reason'});
end
end

