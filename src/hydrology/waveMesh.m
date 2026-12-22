function m=waveMesh(t,c)
%WAVEMESH Ground adjacency, face geometry and cross-slope reconstruction.
assert(c.explicitEdge>0 && 4*c.explicitEdge<=c.cflLimit && c.slopeFloor>0 && ...
    c.solveTol_m>0 && strcmp(c.routing,'reversible'),'Wave:Mesh','Invalid discretization.');
m=runoffMesh(t,c); m.len=m.A./m.w;
if isfield(t,'roofMap'), m.R=t.roofMap; end
m.nface=(t.roughness(m.u(:))+t.roughness(m.v(:)))/2;
m.nface=m.nface(:);
if isfield(t,'outlets')
    m.out=t.outlets(:);
    assert(all(m.ground(m.out)) && all(mod(m.out-1,m.shape(1))==0),'Wave:Outlet','Not south-facing.');
end
m.nOut=reshape(t.roughness(m.out),[],1);
m.visc=c.gravity_mps2/(3*c.nu_m2ps);
m.outDist=t.dy/2; m.touch=m.from+m.to;
% Each cell sees two orthogonal edges. Missing edges contribute zero.
x=find(m.east~=0); y=find(m.north~=0);
M=m.touch(:,x)'*m.touch(:,y)/4;
m.cross=sparse(numel(m.u),numel(m.u));
m.cross(x,y)=M; m.cross(y,x)=M';
m.cross=m.cross*spdiags(m.east+m.north,0,numel(m.u),numel(m.u));
end
