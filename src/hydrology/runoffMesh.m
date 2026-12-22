function m=runoffMesh(t,c)
%RUNOFFMESH Equal-area ground cells. Build oriented faces and roof transfers.
% SI units except Horton rates (mm/h). Direction east/north is positive.
m.shape=size(t.Z); n=numel(t.Z); m.A=t.dx*t.dy;
assert(m.A>0 && t.dx>0 && all(isfinite(t.Z(:))) && all(t.roughness(:)>0),...
    'Runoff:Grid','Bad terrain geometry or roughness.');
m.z=t.Z(:); m.ground=~t.buildingMask(:); m.active=find(m.ground);
assert(~isempty(m.active) && m.ground(t.outlet),'Runoff:Outlet','No valid outlet.');
m.roof=find(~m.ground); m.out=t.outlet;
m.f0=reshape(c.initial_mmph(t.landUse(:)),[],1); m.fc=t.infiltration(:);
assert(all(m.fc>=0 & m.f0>=m.fc) && c.decay_hr>=0,'Runoff:Soil','Require f0 >= fc >= 0.');
% R maps each roof cell to the distinct exterior four-neighbours of its building.
ids=t.buildingID; assert(isequal(ids>0,t.buildingMask),'Runoff:Buildings','Inconsistent footprints.');
rows=cell(max(ids(:)),1); cols=rows; weights=rows;
for b=reshape(unique(ids(ids>0)),1,[])
    roof=find(ids==b);
    dest=find(conv2(double(ids==b),[0 1 0;1 0 1;0 1 0],'same')>0 & ~t.buildingMask);
    assert(~isempty(dest),'Runoff:Roof','Roof without receiving ground.');
    rows{b}=repmat(dest(:),numel(roof),1); cols{b}=repelem(roof(:),numel(dest));
    weights{b}=ones(numel(rows{b}),1)/numel(dest);
end
m.R=sparse(n,n);
if ~isempty(m.roof)
    m.R=sparse(vertcat(rows{:}),vertcat(cols{:}),vertcat(weights{:}),n,n);
    assert(all(abs(full(sum(m.R(:,m.roof),1))-1)<1e-12),'Runoff:Roof','Invalid split.');
end
% Store one entry per unequal-height ground face, oriented from high to low.
K=reshape(1:n,m.shape);
x=reshape(K(:,1:end-1),[],1); y=reshape(K(1:end-1,:),[],1);
i=[x;y]; j=[x+size(K,1);y+1]; horiz=[true(size(x));false(size(y))];
keep=m.ground(i) & m.ground(j);
if ~isfield(c,'routing') || strcmp(c.routing,'downhill'), keep=keep & m.z(i)~=m.z(j); end
i=i(keep); j=j(keep); horiz=horiz(keep);
sgn=sign(m.z(i)-m.z(j)); sgn(sgn==0)=1; flip=sgn<0;
u=i; v=j; u(flip)=j(flip); v(flip)=i(flip);
L=t.dy+(t.dx-t.dy)*horiz; width=m.A./L;
slope=(m.z(u)-m.z(v))./L;
m.u=u; m.v=v; m.w=width;
m.east=sgn.*horiz; m.north=sgn.*(~horiz);
m.drop=m.z(u)-m.z(v);
m.a=sqrt(slope)./reshape(t.roughness(u),[],1);
m.b=c.gravity_mps2*slope/(3*c.nu_m2ps);
m.aOut=sqrt(c.outletSlope)/t.roughness(m.out);
m.bOut=c.gravity_mps2*c.outletSlope/(3*c.nu_m2ps);
m.widthOut=t.dx;
assert(ismember(string(c.closure),["manning","composite"]),'Runoff:Law','Unknown closure.');
if strcmp(c.closure,'manning'), m.b=[]; m.bOut=[]; end
edge=(1:numel(u))';
m.from=sparse(u,edge,ones(size(u)),n,numel(u));
m.to=sparse(v,edge,ones(size(v)),n,numel(u));
m.inc=m.to-m.from;
m.roads=t.roadMask;
assert(ismember(string(c.boundary),["free","closed","stage"]) && c.gate_mps>0 && ...
    c.outletSlope>=0 && c.cflLimit<1 && c.cflLimit>0 && c.nu_m2ps>0,'Runoff:Config','Invalid coefficients.');
end

