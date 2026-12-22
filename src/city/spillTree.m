function [H,parent] = spillTree(Z,outlet)
%SPILLTREE Minimum escape elevation (m) on a four-neighbour bare-earth DEM.
% parent gives a witness path to outlet (MATLAB linear index, root points to itself).
validateattributes(Z,{'double'},{'real','finite','2d','nonempty'});
n=numel(Z);
validateattributes(outlet,{'numeric'},{'scalar','integer','positive','<=',n});
if n==1, H=Z; parent=1; return; end
k=reshape(1:n,size(Z));
a=[reshape(k(1:end-1,:),[],1);reshape(k(:,1:end-1),[],1)];
b=[reshape(k(2:end,:),[],1);reshape(k(:,2:end),[],1)];
z=Z(:);
T=minspantree(graph(a,b,max(z(a),z(b)),n),'Method','sparse');
edges=bfsearch(T,outlet,'edgetonew');
parent=zeros(n,1); parent(outlet)=outlet;
H=Z;
for j=1:size(edges,1)
    u=edges(j,1); v=edges(j,2);
    parent(v)=u;
    H(v)=max(H(u),Z(v));
end
assert(all(parent>0) && all(H>=Z,'all'),'City:Tree','Invalid spill certificate.');
end
