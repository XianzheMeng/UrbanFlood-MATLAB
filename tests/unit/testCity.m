function tests=testCity
tests=functiontests(localfunctions);
end
function setupOnce(t)
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
t.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'src','city')));
c=jsondecode(fileread(fullfile(root,'config','city.json')));
t.TestData.x=cityModel(c);
end
function testArea(t)
u=t.TestData.x.terrain;
verifySize(t,u.Z,[100 100]);
verifyEqual(t,u.xCenters([1 end]),[5 995]);
verifyEqual(t,u.yCenters([1 end]),[5 995]);
verifyEqual(t,sum(ismember(u.landUse,1:4),'all')*u.dx*u.dy,1e6);
verifyTrue(t,all(isfinite(u.Z),'all') && all(u.roughness>=0,'all'));
end
function testDepressions(t)
s=t.TestData.x; u=s.terrain; z=u.Z;
[X,Y]=meshgrid(u.xCenters,u.yCenters);
low=z<circshift(z,1,1) & z<circshift(z,-1,1) & z<circshift(z,1,2) & z<circshift(z,-1,2);
low([1 end],:)=false; low(:,[1 end])=false;
for a=s.cfg.lobes(s.cfg.lobes(:,5)<0,:)'
    verifyLessThanOrEqual(t,min(hypot(X(low)-1000*a(1),Y(low)-1000*a(2))),80);
end
end
function testBowl(t)
z=[0 4 5;4 1 6;6 6 6];
verifyEqual(t,spillTree(z,1),[0 4 5;4 4 6;6 6 6]);
verifyEqual(t,spillTree(-5,1),-5);
end
function testConnectivityOracle(t)
% Independent threshold connectivity on mixed negative/positive terrain.
z=[-2 -1 9 2;5 3 8 0;9 4 5 1];
h=spillTree(z,1);
for a=unique(z(:))'
    wet=false(size(z)); wet(1)=true;
    for j=1:numel(z)
        wet=z<=a & conv2(double(wet),[0 1 0;1 1 1;0 1 0],'same')>0;
    end
    verifyEqual(t,h<=a,wet);
end
end
function testPerturbation(t)
u=t.TestData.x.terrain; z=u.Z;
verifyEqual(t,spillTree(z+5,u.outlet)-5,u.escape_m,'AbsTol',1e-12);
h=spillTree(z+0.03*sin(z),u.outlet);
verifyLessThanOrEqual(t,max(abs(h-u.escape_m),[],'all'),0.03+1e-12);
end
function testRoadIndex(t)
s=t.TestData.x; E=s.roads;
for k=1:height(E)
    verifyEqual(t,find(s.cellToRoad(:,k)),E.gridCells{k});
end
verifyTrue(t,any(sum(s.cellToRoad,2)>1));
verifyFalse(t,any(s.terrain.roadMask & s.terrain.buildingMask,'all'));
end
function testManhattan(t)
s=t.TestData.x; V=s.nodes; E=s.roads;
D=distances(graph(E.fromNode,E.toNode,E.length_m));
verifyEqual(t,D,abs(V.x_m-V.x_m')+abs(V.y_m-V.y_m'),'AbsTol',1e-9);
end
function testBuilding(t)
s=t.TestData.x; B=s.buildings; m=s.terrain.buildingID;
verifyEqual(t,accumarray(m(m>0),100),B.area_m2);
verifyTrue(t,all(B.persons<=B.capacity & B.persons>=0 & B.exitNode<=25));
verifyEqual(t,sum(s.service.assignment,'all')+sum(B.unassigned),sum(B.persons));
end
function testSewer(t)
s=t.TestData.x; Q=s.pipes; N=s.drains;
G=digraph(Q.from,Q.to);
verifyTrue(t,isdag(G) && all(isfinite(distances(G,1:26,27))));
verifyTrue(t,all(N.invert_m(Q.from)>N.invert_m(Q.to)) && all(Q.nominal_m3ps>0));
verifyEqual(t,nnz(s.terrain.drainMask),25);
verifyTrue(t,all(N.x_m>=0 & N.x_m<=1000 & N.y_m>=0 & N.y_m<=1000));
end
function testService(t)
s=t.TestData.x; r=s.service; S=s.shelters; p=s.buildings.persons;
verifyTrue(t,all(isfinite(s.distance_m),'all'));
verifyEqual(t,sum(r.assignment,2),p);
verifyTrue(t,all(S.assigned<=S.capacity));
verifyLessThan(t,sum(r.previous.cut.persons),sum(p));
verifyEqual(t,max(s.distance_m(r.assignment>0)),r.radius_m);
end
function testSplit(t)
r=serviceRadius([1 4;1 2],[3;3],[4 2]);
verifyEqual(t,r.radius_m,2);
verifyEqual(t,r.previous.flow,4);
verifyEqual(t,r.assignment,[3 0;1 2]);
end
function testShortage(t)
r=serviceRadius([1 Inf;Inf 2],[4;1],[2;5]);
verifyEqual(t,r.flow,3); verifyEqual(t,r.radius_m,Inf);
r=serviceRadius(zeros(2,0),[1;2],[]);
verifyEqual(t,r.flow,0);
r=serviceRadius([1;2],[0;0],1); verifyEqual(t,r.radius_m,0);
end
function testSeed(t)
s=t.TestData.x; c=s.cfg; a=rng;
verifyEqual(t,cityModel(c),s);
verifyEqual(t,rng,a);
c.seed=c.seed+1; other=cityModel(c);
verifyNotEqual(t,other.buildings,s.buildings);
end
function testResolution(t)
s=t.TestData.x; c=s.cfg; c.step_m=[5;10];
fine=cityModel(c);
verifySize(t,fine.terrain.Z,[100 200]);
verifyEqual(t,fine.buildings,s.buildings);
c.step_m=[7;10]; verifyError(t,@()terrainGrid(c),'City:Grid');
end
function testAllShelterSubsets(t)
% Independent Hall-type check. Enumerate 2^4 subsets, without a flow solver.
s=t.TestData.x;
for r=[s.service.previous rmfield(s.service,'previous')]
    allowed=s.distance_m<=r.radius_m;
    deficit=zeros(16,1);
    for mask=0:15
        inside=logical(bitget(mask,1:4));
        forced=~any(allowed(:,~inside),2);
        deficit(mask+1)=sum(s.buildings.persons(forced))-sum(s.shelters.capacity(inside));
    end
    verifyEqual(t,max(deficit),sum(s.buildings.persons)-r.flow);
end
end
function testEscapeCertificate(t)
% Every estimated level has a witness and cannot improve across any grid edge.
u=t.TestData.x.terrain; H=u.escape_m; p=u.parent;
verifyEqual(t,H(:),max(u.Z(:),H(p)));
verifyEqual(t,H(u.outlet),u.Z(u.outlet));
for dim=1:2
    for dir=[-1 1]
        near=circshift(H,dir,dim);
        if dim==1, near(1+(dir<0)*(end-1),:)=Inf;
        else, near(:,1+(dir<0)*(end-1))=Inf; end
        verifyTrue(t,all(H<=max(u.Z,near),'all'));
    end
end
for i=1:ceil(log2(numel(H))), p=p(p); end
verifyTrue(t,all(p==u.outlet));
end
function testMatImport(t)
s=t.TestData.x; c=s.cfg;
folder=t.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
file=fullfile(folder.Folder,'z.mat');
Z=[4 3;1 2]; c.extent_m=[20;20]; c.terrainFile=file;
save(file,'Z');
meta=struct('crs','LOCAL_EN','origin_m',[0 0],'unit','m','step_m',[10 10],'rowOrder','SN','noData',-9999);
writelines(string(jsonencode(meta)),[file '.json']);
u=terrainGrid(c); verifyEqual(t,u.Z,Z);
meta.step_m=[5 10]; writelines(string(jsonencode(meta)),[file '.json']);
verifyError(t,@()terrainGrid(c),'City:CRS');
end
function testImport(t)
s=t.TestData.x; c=s.cfg;
folder=t.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
file=fullfile(folder.Folder,'z.csv');
Z=reshape(1:12,3,4); c.extent_m=[40;30]; c.terrainFile=file;
writematrix(flipud(Z),file);
meta=struct('crs','LOCAL_EN','origin_m',[0 0],'unit','m','step_m',[10 10],'rowOrder','NS','noData',-9999);
writelines(string(jsonencode(meta)),[file '.json']);
u=terrainGrid(c); verifyEqual(t,u.Z,Z);
Z(1)=-9999; writematrix(Z,file);
verifyError(t,@()terrainGrid(c),'City:DEM');
meta.unit='ft'; writelines(string(jsonencode(meta)),[file '.json']);
verifyError(t,@()terrainGrid(c),'City:CRS');
end
