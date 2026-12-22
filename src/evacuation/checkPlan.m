function [ok,reason]=checkPlan(R,k,E,V,mass,present)
%CHECKPLAN Validate all branches independently of search cost or optimizer.
% A disconnected component may hold. A reachable origin may not be abandoned.
S=R.city.shelters; n=height(R.city.nodes); r=R.roads; M=height(r);
H=height(S); ok=false; reason="domain";
if numel(mass)~=n*H || numel(E)~=n*H || numel(V)~=n*H || ...
        any(~isfinite([E;V;mass;present])) || any([E;V;mass;present]~=fix([E;V;mass;present])) || ...
        any([E;V;mass;present]<0) || any(E>M | V>n),return;end
reserved=sum(reshape(mass,n,H),1)'+present;
if any(reserved>S.capacity),reason="capacity";return;end
active=S.open & S.safety~="UNSAFE";
if any(~active & reserved>0),reason="shelter";return;end
src=repmat((1:n)',H,1); target=repelem(S.node,n);
used=E>0; a=r.fromNode(E(used));b=r.toNode(E(used));
if any(~((src(used)==a & V(used)==b) | (src(used)==b & V(used)==a))) || any(~used & V>0)
    reason="geometry";return
end
legal=R.stateCode(k,:)'~=4 & floor(R.capacity_ppm(k,:)')>0;
if any(~legal(E(used))),reason="closed";return;end
% Reachability flood-fill on the current undirected graph.
A=sparse(r.fromNode(legal),r.toNode(legal),1,n,n);A=A+A'+speye(n);
reach=false(n,H);reach(sub2ind([n H],S.node,(1:H)'))=active;
for i=1:n
    temp=(A*double(reach))>0;
    if isequal(temp,reach),break;end
    reach=temp;
end
if any(used~=(reach(:) & src~=target)),reason="missing_route";return;end
idx=find(used);offset=(ceil(idx/n)-1)*n;
for i=1:n
    if isempty(idx),break;end
    idx=offset+V(idx); more=used(idx);idx=idx(more);offset=offset(more);
end
if ~isempty(idx),reason="cycle";return;end
ok=true;reason="ok";
end
