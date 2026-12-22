function tests=testApp
tests=functiontests(localfunctions);
end
function setupOnce(t)
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
t.applyFixture(matlab.unittest.fixtures.PathFixture(root));
t.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'src'),'IncludingSubfolders',true));
folder=tempname;t.TestData.c=SimulationController(root,true,folder);
end
function teardownOnce(t)
c=t.TestData.c;c.close();
end
function setup(t)
c=t.TestData.c;c.pause();c.setScenario("S04");
end
function testControllerLifecycle(t)
c=t.TestData.c;c.start();verifyTrue(t,c.running);c.tick();verifyEqual(t,c.frame,2);
c.pause();c.tick();verifyEqual(t,c.frame,2);s=c.step();verifyEqual(t,s.time_s,120);
s=c.reset();verifyEqual(t,s.time_s,0);verifyFalse(t,c.running);
end
function testSnapshotMass(t)
c=t.TestData.c;s=c.step();verifyEqual(t,s.population,sum(s.counts));
verifyGreaterThanOrEqual(t,min(s.depth,[],'all'),0);verifyGreaterThanOrEqual(t,s.risk_person_min,0);
end
function testScenarioValidation(t)
c=t.TestData.c;
for v=["S01","S02","S03","S04","S05"]
    c.setScenario(v);verifyEqual(t,c.scenario,v);
end
before=c.getSnapshot();verifyError(t,@()c.setScenario("S99"),"UI:Scenario");
verifyEqual(t,c.getSnapshot(),before);
end
function testBoundsAreAtomic(t)
c=t.TestData.c;before=c.getSnapshot();
for params=[-1 100 0;151 100 0;100 49 0;100 151 0;100 100 26;100 100 .5;NaN 100 0]'
    args=num2cell(params);denied=false;
    try,c.configure("S04",args{:});catch,denied=true;end
    verifyTrue(t,denied);verifyEqual(t,c.getSnapshot(),before);
end
end
function testLock(t)
c=t.TestData.c;c.start();verifyError(t,@()c.setScenario("S01"),"UI:Running");
verifyError(t,@()c.query("getSimulationSummary",struct),"UI:State");c.pause();
end
function testViewDoesNotChangeState(t)
c=t.TestData.c;a=c.getSnapshot();b=a;b.depth(:)=4;verifyEqual(t,c.getSnapshot(),a);verifyNotEqual(t,b.depth,a.depth);
end
function testNoGPT(t)
c=t.TestData.c;r=c.decisionSummary();verifyEqual(t,r.status,"GPT_NOT_CONFIGURED");
verifyError(t,@()c.query("review",struct),"UI:Tool");
end
function testLog(t)
c=t.TestData.c;c.step();q=readlines(c.logFile,'EmptyLineRule','skip');
r=jsondecode(q(end));verifyEqual(t,string(r.kind),"STEP");verifyEqual(t,r.frame,2);
end
function testStale(t)
c=t.TestData.c;p=c.query("validatePlan",struct('plan',"risk"));v=c.version;verifyTrue(t,p.valid);
c.step();a=c.review(p.proposal,v,"APPROVE");verifyEqual(t,a.code,"DENIED");
end
function testReject(t)
c=t.TestData.c;p=c.query("validatePlan",struct('plan',"risk"));v=c.version;
a=c.review(p.proposal,v,"REJECT");verifyEqual(t,a.code,"REJECTED");
a=c.review(p.proposal,v,"APPROVE");verifyEqual(t,a.code,"DENIED");
end
function testNoPendingAfterReset(t)
c=t.TestData.c;c.query("validatePlan",struct('plan',"risk"));v=c.version;
c.reset();verifyEqual(t,c.pending,"");verifyNotEqual(t,c.version,v);
end
function testExport(t)
c=t.TestData.c;c.step();file=c.export();T=readtable(file);
verifyEqual(t,T.minute,[0;1]);verifyEqual(t,width(T),13);
end
function testSeed(t)
c=t.TestData.c;a=c.generate("模拟记录：",.9,25130);b=c.generate("模拟记录：",.9,25130);
verifyEqual(t,a,b);verifyError(t,@()c.generate("",.9,1),"UI:Prompt");
end

function testLocalCannotAutoApprove(t)
c=SimulationController(t.TestData.c.root,false,tempname);
guard=onCleanup(@()c.close());
p=c.query("validatePlan",struct('plan',"risk"));
a=c.review(p.proposal,c.version,"APPROVE");
verifyTrue(t,p.valid);verifyEqual(t,a.code,"DENIED");verifyEqual(t,a.mode,"LOCAL");
end
