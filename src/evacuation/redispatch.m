function [decision,M]=redispatch(L,node,old,S,w,signals)
%REDISPATCH One decision at a node boundary after a material input change.
% Callers supply remaining demand, already settled occupancy, updated weights
% and one row of trigger flags. Each row is a person, 0 is unassigned.
[trigger,label]=routeTriggers(signals);
assert(isscalar(trigger) && all(node>=1 & node<=L.n) && numel(node)==numel(old));
decision=table(node,old,old,zeros(size(old)),inf(size(old)),...
    'VariableNames',{'node','oldDest','newDest','edge','cost_s'});
M=struct('trigger',trigger,'label',label,'seconds',0,'gap',NaN,'unserved',nnz(old==0));
if ~trigger,return;end
timer=tic;
n=height(S); D=inf(L.n,n);edge=zeros(L.n,n);
free=(S.capacity-S.occupied).*double(S.open & S.safety~="UNSAFE");
assert(all(free>=0));
for j=find(free>0)'
    q=routeSearch(L.xy,L.ends,w,S.node(j),0,"dijkstra");
    D(:,j)=q.dist;edge(:,j)=q.via;
end
[X,info]=beds(D,accumarray(node,1,[L.n,1]),free,"flow");
% Preserve existing reservations within each node whenever the quota permits.
new=zeros(size(old));
for i=1:L.n
    ii=find(node==i); left=X(i,:);
    for j=1:n
        same=ii(old(ii)==j);take=min(left(j),numel(same));
        new(same(1:take))=j;left(j)=left(j)-take;
    end
    queue=ii(new(ii)==0);
    new(queue(1:sum(left)))=repelem((1:n)',left');
end
ok=new>0; key=sub2ind(size(D),node(ok),new(ok));decision.newDest=new;
decision.edge(ok)=edge(key);decision.cost_s(ok)=D(key);
assert(isequal(accumarray([node(ok) new(ok)],1,[L.n n]),X));
assert(all(sum(X,1)'<=free) && all(isfinite(decision.cost_s(ok))));
M.gap=info.dualGap;M.unserved=nnz(~ok);M.seconds=toc(timer);
end
