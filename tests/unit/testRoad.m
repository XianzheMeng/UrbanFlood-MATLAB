function tests=testRoad
tests=functiontests(localfunctions);
end
function setupOnce(t)
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));t.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'src','roads')));t.TestData.c=jsondecode(fileread(fullfile(root,'config','road.json')));
end
function testStates(t)
c=t.TestData.c;[s,f,~]=stateStep(0,0,"OPEN",0,c);verifyEqual(t,s,"OPEN");verifyEqual(t,f,1);[s,~,~]=stateStep(.04,0,"OPEN",300,c);verifyEqual(t,s,"SLOW");[s,~,~]=stateStep(.12,0,"SLOW",300,c);verifyEqual(t,s,"RESTRICTED");[s,~,~]=stateStep(.3,0,"RESTRICTED",300,c);verifyEqual(t,s,"CLOSED");
end
function testHold(t) % Preserve the original two-sided hold as a control.
c=t.TestData.c;c.holdOnRise=true;[s,~,~]=stateStep(.3,0,"OPEN",0,c);verifyEqual(t,s,"OPEN");[s,~,~]=stateStep(.3,0,"OPEN",120,c);verifyEqual(t,s,"CLOSED");
end
function testRelease(t)
c=t.TestData.c;[s,~,~]=stateStep(.01,0,"CLOSED",300,c);verifyEqual(t,s,"RESTRICTED");[s,~,~]=stateStep(.01,0,"RESTRICTED",300,c);verifyEqual(t,s,"SLOW");
end
function testCapacity(t)
c=t.TestData.c;[~,a,~]=stateStep(0,0,"OPEN",300,c);[~,b,~]=stateStep(.11,0,"OPEN",300,c);[~,d,~]=stateStep(.3,0,"OPEN",300,c);verifyGreaterThanOrEqual(t,a,b);verifyGreaterThanOrEqual(t,b,d);verifyEqual(t,d,0);
end

function testImmediateRise(t)
c=t.TestData.c;
verifyEqual(t,stateStep(.25,0,"OPEN",0,c),"CLOSED");
verifyEqual(t,stateStep(0,1,"SLOW",1,c),"CLOSED");
verifyEqual(t,stateStep(0,.5,"OPEN",0,c),"RESTRICTED");
end
function testExactClock(t)
c=t.TestData.c;
B=roadTimeline([0;60;179;180;300;420],[0;.3;0;0;0;0],zeros(6,1),c);
verifyEqual(t,B,[1;4;4;3;2;1]);
end
function testBands(t)
c=t.TestData.c;
verifyEqual(t,stateStep(.201,0,"CLOSED",300,c),"CLOSED");
verifyEqual(t,stateStep(.20,.80,"CLOSED",120,c),"RESTRICTED");
verifyEqual(t,stateStep(.08,0,"RESTRICTED",120,c),"SLOW");
verifyEqual(t,stateStep(.02,.351,"SLOW",120,c),"SLOW");
verifyEqual(t,stateStep(.02,.35,"SLOW",120,c),"OPEN");
end
function testInvalid(t)
verifyError(t,@()stateStep(NaN,0,"OPEN",0,t.TestData.c),'Road:Input');
verifyError(t,@()stateStep(0,-1,"OPEN",0,t.TestData.c),'Road:Input');
end
function testMonotone(t)
c=t.TestData.c;
for s=string(c.states)'
    for age=[0 120]
        a=zeros(7,6); i=0;
        for d=[0 .02 .03 .08 .10 .20 .25]
            i=i+1;j=0;
            for v=[0 .35 .49 .5 .8 1]
                j=j+1;[~,a(i,j)]=stateStep(d,v,s,age,c);
            end
        end
        verifyTrue(t,all(diff(a)<=0,'all') && all(diff(a,1,2)<=0,'all'));
    end
end
end
function testQueue(t)
P=roadProbe([0;60;120;180],[1.7;0;4],[2;2;0]);
verifyEqual(t,P.queue,[1;3;0]);verifyEqual(t,P.served,[1;0;3]);
verifyTrue(t,isnan(P.ratio(2)));verifyEqual(t,P.ratio(3),.75);
end
function testCutoff(t)
v=carLimit(0:500,t.TestData.c);
verifyTrue(t,all(diff(v)<=0));verifyEqual(t,v(301:end),zeros(1,201));
verifyEqual(t,v(126),31.8948,'AbsTol',1e-9);
end
function testGraph(t)
R.city.nodes=table((1:3)','VariableNames',{'nodeID'});
R.roads=table([1;2;1],[2;3;3],[10;20;30],'VariableNames',{'fromNode','toNode','edgeID'});
R.stateCode=[1 1 4;4 1 4]; R.travel_s=[2 3 1;1 3 1];
G=roadGraph(R,1);verifyEqual(t,shortestpath(G,1,3),[1 2 3]);
verifyEmpty(t,shortestpath(roadGraph(R,2),1,3));
end
function testCells(t)
city.roads=table({[1;2;3;4]},'VariableNames',{'gridCells'});
v=struct('u',[0;3;0;0],'v',[0;4;0;0]);
[d,s,a,p]=roadMetrics(city,[0;0;0;1],v,t.TestData.c);
verifyEqual(t,[d s a p],[1 5 .25 1]);
end
