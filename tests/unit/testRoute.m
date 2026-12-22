function tests=testRoute
tests=functiontests(localfunctions);
end
function setupOnce(t)
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
for d=["evacuation","hydrology","people"]
    t.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'src',d)));
end
[t.TestData.R,t.TestData.c]=peopleInputs(root);
t.TestData.opt=jsondecode(fileread(fullfile(root,'config','route.json')));
end
function testShortest(t)
xy=[0 0;1 0;1 1;2 1]; ends=[1 2;1 3;2 4;3 4];
for a=["astar","dijkstra"]
    q=routeSearch(xy,ends,[2 5 4 3],1,4,a);
    verifyEqual(t,q.nodes,[1 2 4]); verifyEqual(t,q.edges,[1 3]); verifyEqual(t,q.cost,6);
    q=routeSearch(xy,ends,[Inf 5 4 3],1,4,a); verifyEqual(t,q.cost,8);
end
end
function testCut(t)
q=routeSearch([0 0;1 0],[1 2],Inf,1,2,"astar");
verifyEqual(t,q.reason,"unreachable"); verifyEmpty(t,q.edges); verifyEqual(t,q.cost,Inf);
end
function testIdentity(t)
q=routeSearch([0 0;1 0],[1 2],2,2,2,"astar");verifyEqual(t,q.nodes,2);verifyEqual(t,q.cost,0);
end
function testInvalid(t)
verifyError(t,@()routeSearch([0 0;1 0],[1 2],-1,1,2,"astar"),'Route:Data');
end
function testReassignment(t)
D=[1 2;2 100];[~,g]=beds(D,[1;1],[1;1],"greedy");
[x,f]=beds(D,[1;1],[1;1],"flow");
verifyEqual(t,x,[0 1;1 0]);verifyEqual(t,g.sum_m,101);verifyEqual(t,f.sum_m,4);verifyEqual(t,f.dualGap,0);
end
function testShortage(t)
[x,f]=beds([1 Inf;2 3],[4;5],[2;4],"flow");
verifyEqual(t,sum(x,'all'),6); verifyEqual(t,sum(f.missing),3); verifyEqual(t,x(1,2),0);
end
function testNoService(t)
[x,f]=beds(Inf(2),[4;5],[3;3],"flow");verifyEqual(t,x,zeros(2));verifyEqual(t,sum(f.missing),9);
end
function testClosedShelter(t)
R=t.TestData.R; P=spawnPeople(R,t.TestData.c);
R.city.shelters.open(1)=false; R.city.shelters.safety(3)="UNSAFE"; R.city.shelters.occupied(2)=100;
[a,x,f]=routeReserve(R,P,"flow");
verifyEqual(t,sum(x(:,[1 3]),'all'),0); verifyEqual(t,sum(x(:,2)),2850);
verifyEqual(t,nnz(a.destinationShelter==0),sum(f.missing));
end
function testNoLeak(t)
R=t.TestData.R; c=t.TestData.c; o=t.TestData.opt;
q=zeros(42,1); a=routeForecast(R,c,o,29,q);
R.depth_m(30:end,:)=100; R.speed_mps(30:end,:)=100;
R.stateCode(30:end,:)=4;R.walk_mps(30:end,:)=0;R.capacity_ppm(30:end,:)=0;
b=routeForecast(R,c,o,29,q); verifyEqual(t,a,b);
end
function testQueueCost(t)
R=t.TestData.R; q=zeros(42,1);q(1)=90;
a=routeForecast(R,t.TestData.c,t.TestData.opt,1,q);verifyEqual(t,a.wait(1),60);
verifyEqual(t,a.total(1),204);
end
function testLimit(t)
R=t.TestData.R;c=t.TestData.c; o=t.TestData.opt;
R.depth_m(1:6,1)=linspace(.05,.20,6); R.speed_mps(6,1)=0;
a=routeForecast(R,c,o,6,zeros(42,1));
verifyEqual(t,a.limit(1),100,'AbsTol',1e-8);verifyTrue(t,isinf(a.total(1)));
end
function testTriggers(t)
[flags,labels]=routeTriggers([logical(eye(9));false(1,9);true(1,9)]);
verifyTrue(t,all(flags(1:9)) && ~flags(10)); verifyEqual(t,numel(unique(labels)),11);
end
function testSlowdown(t)
R=t.TestData.R; c=t.TestData.c; o=t.TestData.opt;
W=routeForecast(R,c,o,29,zeros(42,1));
verifyTrue(t,W.strict(25));verifyFalse(t,W.forbid(25));
end
function testUnchanged(t)
R=t.TestData.R; c=t.TestData.c; o=t.TestData.opt;
q=zeros(42,1);o.guard_s=0;W=routeForecast(R,c,o,1,q);
verifyFalse(t,any(W.strict));verifyEqual(t,W.total,W.travel);
end
function testFlowCost(t)
R=t.TestData.R;P=spawnPeople(R,t.TestData.c);[A,X,s]=routeReserve(R,P,"flow");
verifyEqual(t,accumarray([A.buildingID A.destinationShelter],1),X);
verifyEqual(t,A.id,P.id);verifyEqual(t,s.dualGap,0,'AbsTol',1e-7);
end
function testMPC(t)
R=t.TestData.R;c=t.TestData.c;o=t.TestData.opt;L=routeInit(R,o,"mpc");q=zeros(1,height(R.roads));L=routeUpdate(L,R,c,29,q);verifyTrue(t,all(L.mpc.feasible(29,:)>0));verifyTrue(t,isfinite(L.mpc.score(29)));verifyTrue(t,all(L.weight(:,29)>0 | isinf(L.weight(:,29))));
end
