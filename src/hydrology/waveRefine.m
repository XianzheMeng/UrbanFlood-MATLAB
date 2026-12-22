function [b,r]=waveRefine(t,f,c)
%WAVEREFINE Split each parent into four children, without moving walls.
% Keep parent ground source exactly, including received roof rain.
m=waveMesh(t,c); b=t; b.dx=t.dx/2; b.dy=t.dy/2;
b.xCenters=((1:2*size(t.Z,2))-.5)*b.dx;
b.yCenters=((1:2*size(t.Z,1))-.5)*b.dy;
[X,Y]=meshgrid(b.xCenters,b.yCenters);
X=min(max(X,min(t.xCenters)),max(t.xCenters));
Y=min(max(Y,min(t.yCenters)),max(t.yCenters));
b.Z=interp2(t.xCenters,t.yCenters,t.Z,X,Y,'linear');
for name=["roughness","buildingMask","buildingID","landUse","infiltration","roadMask"]
    b.(name)=repelem(t.(name),2,2);
end
index=repelem(reshape(1:numel(t.Z),size(t.Z)),2,2);
b.outlets=find(index==t.outlet & repmat((1:size(index,1))'==1,1,size(index,2)));
assert(numel(b.outlets)==2 && b.dx*numel(b.outlets)==t.dx,'Wave:Width','Outlet width changed.');
b.outlet=b.outlets(1);
P=sparse((1:numel(index))',index(:),1,numel(index),numel(t.Z));
b.roofMap=P*m.R*P'/4;
r=f; r.shape=size(b.Z); r.x=b.xCenters; r.y=b.yCenters; r.cell_m2=b.dx*b.dy;
if f.spec.spatial
    r.left=f.left(index(:),:); r.right=f.right(index(:),:);
    assert(max(abs(b.roofMap*r.left-P*(m.R*f.left)),[],'all')<1e-10,'Wave:Roof','Source mismatch.');
end
end
