function q=routeSearch(xy,ends,w,source,target,method)
%ROUTESEARCH Exact positive-weight undirected search. Inf removes an edge.
% xy in m, w in equivalent seconds, target=0 requests a full Dijkstra tree.
n=size(xy,1); w=w(:); u=ends(:,1); v=ends(:,2);
assert(all(w>0) && numel(w)==numel(u) && ismember(method,["astar","dijkstra"]) ...
    && ismember(source,1:n) && ismember(target,0:n),'Route:Data','Invalid search.');
h=zeros(n,1);
if method=="astar"
    assert(target>0);
    len=hypot(xy(u,1)-xy(v,1),xy(u,2)-xy(v,2));
    usable=len>0 & isfinite(w);
    if any(usable)
        h=min(w(usable)./len(usable)).*hypot(xy(:,1)-xy(target,1),xy(:,2)-xy(target,2));
    end
end
dist=inf(n,1); dist(source)=0; done=false(n,1); prev=zeros(n,1); via=prev;
for k=1:n
    f=dist+h; f(done)=Inf; [best,a]=min(f);
    if ~isfinite(best),break;end
    done(a)=true;
    if a==target, break; end
    for e=find((u==a | v==a) & isfinite(w))'
        b=u(e)+v(e)-a; alt=dist(a)+w(e);
        if ~done(b) && (alt<dist(b) || (alt==dist(b) && e<via(b)))
            prev(b)=a; via(b)=e; dist(b)=alt;
        end
    end
end
q=struct('cost',Inf,'nodes',[],'edges',[],'reason',"unreachable",'expanded',nnz(done),...
    'dist',dist,'prev',prev,'via',via);
if target==0, q.reason="tree";return;end
if ~done(target),return;end
q.cost=dist(target);q.reason="ok";q.nodes=target;
while q.nodes(1)~=source
    a=q.nodes(1); q.nodes=[prev(a) q.nodes]; q.edges=[via(a) q.edges];
end
end
