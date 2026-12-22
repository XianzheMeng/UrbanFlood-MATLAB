function tests=testPeople
tests=functiontests(localfunctions);
end
function setupOnce(t)
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
t.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'src','people')));
t.TestData.root=root;
t.TestData.c=jsondecode(fileread(fullfile(root,'config','people.json')));
end
function testPartialEdge(t)
[done,x]=agentMove([0;8;4],[10;10;10],[1;1;0],3);
verifyEqual(t,x,[3;10;4]);verifyEqual(t,done,[false;true;false]);
end
function testInvalidMove(t)
verifyError(t,@()agentMove(0,1,-1,1),'Agent:Move');
end
function testSlots(t)
for dt=[5 10 20 60]
    n=0;
    for k=0:dt:60-dt, n=n+agentSlots([0 7.2 14.4 90],dt,k); end
    verifyEqual(t,n,[0 7 14 90]);
end
end
function testFIFO(t)
yes=agentQueue([1;1;1;2;0],[5;4;4;1;1],[0;.8;.2;.1;.1],[1 0]);
verifyEqual(t,yes,[false;false;true;false;false]);
end
function testRisk(t)
c=t.TestData.c; [r,s]=agentRisk([0;.25;.25],[0;1;1],[1;1;2],60,c);
verifyEqual(t,r,[0;2;2.8],'AbsTol',1e-12); verifyEqual(t,s,[0;60;60]);
end
function testWetSpeed(t)
[fit,T]=walkBench(fullfile(t.TestData.root,'data','people','walk.csv'),t.TestData.c);
verifyTrue(t,fit.passed); verifyTrue(t,all(diff(T.model_mps)<0));
verifyEqual(t,nnz(T.subset=="check"),3);
end
function testDetour(t)
[R,c]=tiny(t); L=agentPolicy(R,c);
verifyEqual(t,L.edge(1,:),[1 3 0]);verifyEqual(t,L.next(1,:),[2 3 0]);
verifyEqual(t,L.cost(1,1),16);verifyTrue(t,isinf(L.cost(1,3)));
end
function [R,c,P]=tiny(t)
c=t.TestData.c;c.alarm_s=0;c.step_s=10;c.fit=struct('b',1,'p',1);
R.city.nodes=table((1:3)','VariableNames',{'nodeID'});
R.city.shelters=table(3,3,true,'VariableNames',{'node','capacity','open'});
R.roads=table([1;2;1],[2;3;3],[10;10;30],'VariableNames',{'fromNode','toNode','length_m'});
R.time_s=[0;60;120];R.stateCode=[1 1 1;4 1 1;4 4 4]; R.speed_mps=zeros(3); R.depth_m=zeros(3);
R.walk_mps=1.25*(R.stateCode~=4); R.capacity_ppm=60*(R.stateCode~=4);
P=table((1:3)',ones(3,1),ones(3,1),ones(3,1),[1;1;1],[0;60;90],ones(3,1),...
    10*ones(3,1),[.1;.2;.3],'VariableNames',{'id','buildingID','originNode','destinationShelter',...
    'speed_mps','responseDelay_s','priorityClass','access_m','tie'});
end
function testNetwork(t)
[R,c,P]=tiny(t); L=agentPolicy(R,c);
Z=simPeople(R,P,c,L,true);
verifyEqual(t,Z.P.arrivalTime_s(1:2),[30;100]);
verifyEqual(t,Z.counts(end,[5 8]),[2 1]);
verifyTrue(t,all(sum(Z.counts,2)==3));
verifyEqual(t,Z.entries.edgeID,[1;2;3;3]);
end
function testStranded(t)
[R,c,P]=tiny(t); L=agentPolicy(R,c);
Z=simPeople(R,P,c,L,false);
verifyEqual(t,Z.counts(end,[5 8]),[1 2]);
verifyEqual(t,Z.counts(end-1,6),2);
c.rescueTime_s=90;c.rescueID=2;
Z=simPeople(R,P,c,L,false);verifyEqual(t,Z.counts(end,[5 7 8]),[1 1 1]);
end
function testMidLink(t)
[R,c,P]=tiny(t); P.responseDelay_s(1)=40; P.speed_mps(1)=1;
R.roads.length_m(1)=15; L=agentPolicy(R,c);
Z=simPeople(R,P,c,L,true);
verifyEqual(t,double(Z.history.position(1,7:end)),10*ones(1,7));
verifyEqual(t,double(Z.history.state(1,7)),6);
end
function testCapacity(t)
[R,c,P]=tiny(t); L=agentPolicy(R,c);R.city.shelters.capacity=2;
verifyError(t,@()simPeople(R,P,c,L,true),'Agent:Reservation');
end
function testReversal(t)
% Replanning at the far vertex may immediately reverse an undirected edge.
[R,c,P]=tiny(t); P=P(1,:);P.responseDelay_s=40;
R.time_s=[0;60;120]; R.stateCode=[1 1 1;1 4 1;1 4 1];
R.walk_mps=1.25*(R.stateCode~=4);R.capacity_ppm=60*(R.stateCode~=4);
L=agentPolicy(R,c); Z=simPeople(R,P,c,L,true);
verifyEqual(t,Z.entries.edgeID,[1;1;3]);
verifyEqual(t,Z.entries.fromNode,[1;2;1]);
verifyEqual(t,Z.P.arrivalTime_s,100);
end
function testDisconnectedRisk(t)
[R,~,~]=tiny(t); R.depth_m(1,:)=[.1 .2 .3];
[h,v]=agentField(R,1,1,0,[.5 0 .5]);
verifyEqual(t,h,.2,'AbsTol',1e-12); verifyEqual(t,v,0);
end
