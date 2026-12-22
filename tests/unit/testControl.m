function tests=testControl
tests=functiontests(localfunctions);
end
function setupOnce(t)
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
for d=["evacuation","hydrology","people","optimization"]
    t.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'src',d)));
end
[R,c]=peopleInputs(root);o=jsondecode(fileread(fullfile(root,'config','route.json')));
L=routeInit(R,o,"mpc");t.TestData=struct('R',R,'c',c,'L',L);
end
function testPopulation(t)
d=t.TestData;verifyEqual(t,sum(d.L.demand),sum(d.R.city.buildings.persons));
verifyEqual(t,sum(reshape(d.L.demand,d.L.n,[])),sum(d.R.city.service.assignment));
end
function testNonanticipation(t)
d=t.TestData;A=d.R;L=d.L;q=zeros(size(L.length));
x=routeUpdate(L,A,d.c,29,q);
for f=["depth_m","speed_mps","capacity_ppm","walk_mps","stateCode"],A.(f)(30:end,:)=NaN;end
L.rain(30:end)=NaN;y=routeUpdate(L,A,d.c,29,q);
verifyTrue(t,isequaln(x.mpc,y.mpc));
end
function testReject(t)
d=t.TestData;L=routeUpdate(d.L,d.R,d.c,1,zeros(size(d.L.length)));
e=L.edge(:,1);v=L.next(:,1);S=L.present;S(1)=1e5;
[ok,msg]=checkPlan(d.R,1,e,v,L.demand,S);verifyFalse(t,ok);verifyEqual(t,msg,"capacity");
i=find(e>0,1);v(i)=0;
[ok,msg]=checkPlan(d.R,1,e,v,L.demand,L.present);verifyFalse(t,ok);verifyEqual(t,msg,"geometry");
end
function testMissing(t)
d=t.TestData;L=d.L;v=zeros(size(L.demand));
[ok,msg]=checkPlan(d.R,1,v,v,L.demand,L.present);
verifyFalse(t,ok);verifyEqual(t,msg,"missing_route");
end
function testClosed(t)
d=t.TestData;L=routeUpdate(d.L,d.R,d.c,1,zeros(size(d.L.length)));R=d.R;
R.stateCode(1,:)=4;R.capacity_ppm(1,:)=0;R.walk_mps(1,:)=0;
[ok,msg]=checkPlan(R,1,L.edge(:,1),L.next(:,1),L.demand,L.present);
verifyFalse(t,ok);verifyEqual(t,msg,"closed");
x=routeUpdate(d.L,R,d.c,1,zeros(size(L.length)));
verifyTrue(t,all(x.edge(:,1)==0) && isfinite(x.mpc.score(1)));
end
function testEqualTrees(t)
d=t.TestData;L=routeUpdate(d.L,d.R,d.c,1,zeros(size(d.L.length)));
verifyEqual(t,range(L.mpc.objective(1,:)),0,'AbsTol',1e-10);
end
function testPareto(t)
v=paretoMPC([1 1;1 1;2 3;0 0;0 2],[1;1;1;0;1]);
verifyEqual(t,v,logical([1;1;0;0;1]));
end
function testGA(t)
a=t.TestData.L.opt.ctrl;a.gaRuns=2;a.gaGen=5;a.gaPopulation=8;
[G,D]=sequenceGA([1 Inf;Inf 1;1 Inf],a);
verifyEqual(t,G.optimum,3+2*a.switchCost,'AbsTol',1e-8);
verifyEqual(t,D,[1 2 1;1 2 1]);
end
