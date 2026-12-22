function L=routeUpdate(L,R,c,k,queue)
%ROUTEUPDATE Rebuild four trees from current frame and previous substep queue.
clock=tic; o=L.opt;
if L.mode=="mpc", L=routeMPC(L,R,c,o,k,queue); return; end
W=routeForecast(R,c,o,k,queue);
w=W.total;
if L.mode=="progressive"
    w=W.safe+o.queueWeight*W.wait; W.forbid=W.strict; w(W.forbid)=Inf;
elseif L.mode=="distance"
    w=L.length/c.reference_mps; w(W.closed)=Inf;
elseif L.mode=="risk"
    w=W.safe;
elseif L.mode=="queue"
    w=W.safe+o.queueWeight*W.wait;
elseif L.mode=="guard"
    w=W.safe; w(W.forbid)=Inf;
end
for s=1:height(R.city.shelters)
    ids=(1:L.n)+(s-1)*L.n;
    if ~R.city.shelters.open(s) || R.city.shelters.safety(s)=="UNSAFE", continue; end
    q=routeSearch(L.xy,L.ends,w,R.city.shelters.node(s),0,"dijkstra");
    L.cost(ids,k)=q.dist; L.edge(ids,k)=q.via; L.next(ids,k)=q.prev;
end
L.weight(:,k)=w; L.limit(:,k)=W.limit; L.wait(:,k)=W.wait;
L.block(:,k)=W.forbid; L.elapsed_s(k)=toc(clock);
end




