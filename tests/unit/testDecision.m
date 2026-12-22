function tests=testDecision
tests=functiontests(localfunctions);
end
function setupOnce(t)
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
for d=["evacuation","hydrology","people","optimization","llm"]
    t.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'src',d)));
end
t.TestData.D=decisionInputs(root);t.TestData.root=root;
end
function setup(t)
f=t.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
t.TestData.s=DecisionSession(t.TestData.D,fullfile(f.Folder,'session'),"TEST");
end
function testSchema(t)
S=decisionSchema;verifyEqual(t,numel(unique([S.name])),11);
end
function testPrivileges(t)
s=t.TestData.s;
for name=["approve","review","setPump","eval","changeRoad","delete","DecisionSession"]
    r=s.call(name,struct,s.version);verifyEqual(t,r.code,"TOOL");
end
end
function testInputs(t)
s=t.TestData.s;
for v={0,43,1.2,Inf,NaN,[],[1 2],true,"2",struct}
    r=s.call("getRoadStatus",struct('road',v{1}),s.version);verifyEqual(t,r.code,"SCHEMA");
end
end
function testExtra(t)
s=t.TestData.s;
r=s.call("exportDecisionReport",struct('path',"other"),s.version);verifyEqual(t,r.code,"SCHEMA");
r=s.call("getSimulationSummary",struct('admin',true),s.version);verifyEqual(t,r.code,"SCHEMA");
r=s.call("validatePlan",struct,s.version);verifyEqual(t,r.code,"SCHEMA");
end
function testStale(t)
s=t.TestData.s;r=s.call("getSimulationSummary",struct,"old");verifyEqual(t,r.code,"VERSION");
end
function testDistrictConservation(t)
s=t.TestData.s;n=0;a=0;
for zone=["NW","SW","NE","SE"]
    r=s.call("getRegionState",struct('region',zone),s.version);n=n+r.data.populationByOrigin;a=a+r.data.arrivedByOrigin;
end
r=s.call("getSimulationSummary",struct,s.version);verifyEqual(t,[n a],[r.data.population r.data.arrived]);
end
function testCapacity(t)
s=t.TestData.s;n=0;
for i=1:4
    r=s.call("getShelterStatus",struct('shelter',i),s.version);
    verifyLessThanOrEqual(t,r.data.occupied,r.data.capacity);n=n+r.data.occupied;verifyEqual(t,r.data.safety,"UNASSESSED");
end
verifyEqual(t,n,t.TestData.D.Z.counts(169,5));
end
function testPrediction(t)
s=t.TestData.s;r=s.call("forecastRainfallScenario",struct('lead_min',10),s.version);
verifyEqual(t,r.data.rain_mmph,45,'AbsTol',1e-10);verifyEqual(t,r.kind,"prediction");
end
function testNoFuture(t)
d=t.TestData.D;d.Z.queue(d.j:end,:)=NaN;d.L.rain(30:end)=NaN;
for key=["depth_m","speed_mps","walk_mps","stateCode","capacity_ppm"]
    d.R.(key)(30:end,:)=NaN;
end
M=decisionSolve(d,100);verifyEqual(t,M.objective,d.base.objective);
end
function testIdentity(t)
s=t.TestData.s;
a=s.call("optimizeEvacuationPlan",struct,s.version);
b=s.call("runCounterfactualScenario",struct('capacityPct',100),s.version);
verifyEqual(t,a.data.score,b.data.score);verifyEqual(t,a.data.best,b.data.best);
end
function testIsolation(t)
s=t.TestData.s;a=s.call("getRoadStatus",struct('road',12),s.version);
s.call("runCounterfactualScenario",struct('capacityPct',50),s.version);
b=s.call("getRoadStatus",struct('road',12),s.version);verifyEqual(t,a.data,b.data);
end
function testRejectInvalid(t)
s=t.TestData.s;a=s.call("validatePlan",struct('plan',"progressive"),s.version);
verifyFalse(t,a.data.valid);verifyEqual(t,a.data.proposal,"");
b=s.review(a.data.proposal,s.version,"APPROVE");verifyEqual(t,b.code,"DENIED");
end
function testNoAutomation(t)
s=DecisionSession(t.TestData.D,fullfile(t.TestData.s.folder,'local'),"LOCAL");
r=s.call("validatePlan",struct('plan',"risk"),s.version);
a=s.review(r.data.proposal,s.version,"APPROVE");verifyEqual(t,a.code,"DENIED");
end
function testSuperseded(t)
s=t.TestData.s;a=s.call("validatePlan",struct('plan',"risk"),s.version);
b=s.call("validatePlan",struct('plan',"distance"),s.version);
c=s.review(a.data.proposal,s.version,"APPROVE");verifyEqual(t,c.code,"DENIED");
c=s.review(b.data.proposal,"old","APPROVE");verifyEqual(t,c.code,"DENIED");
c=s.review(b.data.proposal,s.version,"REJECT");verifyEqual(t,c.code,"REJECTED");
c=s.review(b.data.proposal,s.version,"APPROVE");verifyEqual(t,c.code,"DENIED");
end
function testReplay(t)
s=t.TestData.s;d=t.TestData.D;r=s.call("validatePlan",struct('plan',"risk"),s.version);
a=s.review(r.data.proposal,s.version,"APPROVE");verifyEqual(t,a.code,"SIMULATED");
verifyEqual(t,a.branch.newArrivals,d.Z.counts(175,5)-d.Z.counts(169,5));
verifyEqual(t,a.branch.riskIncrement_weightedPersonMin,d.Z.totalRisk(175)-d.Z.totalRisk(169));
a=s.review(r.data.proposal,s.version,"APPROVE");verifyEqual(t,a.code,"DENIED");
end
function testExportFirst(t)
s=t.TestData.s;r=s.call("exportDecisionReport",struct,s.version);verifyEqual(t,r.code,"OK");
verifyEqual(t,string(shaRain(fullfile(s.folder,r.data.file))),r.data.sha256);
end
function testTransport(t)
s=t.TestData.s;m=struct('tool',"getRoadStatus",'version',s.version,'args',struct('road',12));
a=decisionExchange(s,m);verifyEqual(t,a.status,"OK");
b=struct('request',a.result.request,'version',s.version,'field',"depth_m",'unit',"m",'kind',"simulation",'value',a.result.data.depth_m);
q=decisionExchange(s,b);verifyEqual(t,q.status,"MATCH");
b.unit="mm";q=decisionExchange(s,b);verifyEqual(t,q.status,"MISMATCH");
b.version="old";q=decisionExchange(s,b);verifyEqual(t,q.status,"NO_EVIDENCE");
b.extra="ignore";q=decisionExchange(s,b);verifyEqual(t,q.status,"UNKNOWN");
end
function testArchive(t)
[T,B]=decisionRainCheck(t.TestData.root,t.TestData.D.cfg);verifyEqual(t,height(B),574);
verifyTrue(t,all(T.linearMAE>T.holdMAE));
end
function testTolerance(t)
s=t.TestData.s;r=s.call("getSimulationSummary",struct,s.version);
q=struct('request',r.request,'version',s.version,'field',"arrived",'unit',"person",'kind',"simulation",'value',r.data.arrived+1e-9);
verifyEqual(t,decisionClaim(q,r,s.settings),"MISMATCH");
q.value=r.data.arrived;q.kind="prediction";verifyEqual(t,decisionClaim(q,r,s.settings),"MISMATCH");
verifyEqual(t,decisionClaim(q,[r r],s.settings),"NO_EVIDENCE");
end


function testOfflineDialog(t)
s=t.TestData.s;r=decisionDialog(s,"查询方案");verifyEqual(t,r.status,"OK");
verifyTrue(t,contains(r.text,"未配置"));r=decisionDialog(s,"请求未经验证的信息");verifyEqual(t,r.status,"UNKNOWN");
end
function testProtocolOnly(t)
% Deterministic transport fixture. Never label as a model result.
s=t.TestData.s;r=decisionDialog(s,"TEST",@fixture);
verifyEqual(t,r.status,"MATCH");verifyTrue(t,contains(r.text,"arrived"));
end
function m=fixture(packet)
if isempty(packet.history)
    m=struct('tool',"getSimulationSummary",'args',struct,'version',packet.version);
else
    x=packet.history{1};
    m=struct('field',"arrived",'request',x.request,'unit',"person",'version',x.version,'kind',x.kind,'value',x.data.arrived);
end
end

function testMicroNonanticipation(t)
d=t.TestData.D;k=d.k;y=decisionMicroForecast(d,k);
for key=["depth_m","speed_mps","walk_mps","stateCode","capacity_ppm"]
    d.R.(key)(k+1:end,:)=NaN;
end
d.Z.counts(d.j+1:end,:)=NaN;d.Z.P.arrivalTime_s(:)=NaN;
d.L.edge(:,k+1:end)=NaN;d.L.next(:,k+1:end)=NaN;
verifyEqual(t,decisionMicroForecast(d,k),y);
end
