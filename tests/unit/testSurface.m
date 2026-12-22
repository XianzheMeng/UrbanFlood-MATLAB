function tests=testSurface
tests=functiontests(localfunctions);
end
function setupOnce(t)
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
t.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'src','hydrology')));
t.TestData.c=jsondecode(fileread(fullfile(root,'config','surface.json')));
t.TestData.root=root;
end
function [g,f,c]=box(t,z,r)
c=t.TestData.c; c.end_s=60; c.frame_s=10; c.vector_min=0;
c.boundary='closed';
g=struct('Z',z,'dx',10,'dy',10,'outlet',1,'roughness',0.025*ones(size(z)),...
    'landUse',3*ones(size(z)),'infiltration',zeros(size(z)),...
    'roadMask',true(size(z)),'buildingMask',false(size(z)),'buildingID',zeros(size(z)));
f=struct('shape',size(z),'a',0,'b',60,'left',r,'right',r,...
    'spec',struct('spatial',false,'id','unit'));
end
function testNoWater(t)
[g,f,c]=box(t,[1 2;1 3],0);
s=surfaceRun(g,f,c);
verifyEqual(t,s.ledger.storage_m3,zeros(61,1));
verifyEqual(t,s.ledger.maxSpeed_mps,zeros(61,1));
end
function testConstant(t)
[g,f,c]=box(t,0,60);
s=surfaceRun(g,f,c);
verifyEqual(t,s.frames(end),0.001,'AbsTol',1e-14);
verifyEqual(t,s.ledger.storage_m3(end),0.1,'AbsTol',1e-12);
end
function testHortonIntegral(t)
exact=18+27*(1-exp(-3))/3;
verifyEqual(t,hortonDepth(45,18,3,0,3600)*1000,exact,'AbsTol',1e-12);
verifyEqual(t,hortonDepth(45,18,0,0,3600),.045,'AbsTol',1e-12);
end
function testPonded(t)
[g,f,c]=box(t,0,100);g.landUse=1;g.infiltration=18;
s=surfaceRun(g,f,c);
verifyEqual(t,s.ledger.inf_m3(end),100*hortonDepth(45,18,3,0,60),'AbsTol',1e-12);
verifyGreaterThan(t,s.frames(end),0);
end
function testLimited(t)
[g,f,c]=box(t,0,0.001);g.landUse=1;g.infiltration=18;
s=surfaceRun(g,f,c);
verifyEqual(t,s.ledger.storage_m3(end),0);
verifyEqual(t,s.ledger.inf_m3(end),s.ledger.rain_m3(end),'AbsTol',1e-13);
end
function testLakeAtRest(t)
[g,f,c]=box(t,[0 .1;.2 .3],0);
initial=.4-g.Z; s=surfaceRun(g,f,c,initial);
verifyEqual(t,s.frames(:,:,end),initial,'AbsTol',1e-12);
end
function testClosedTransfer(t)
[g,f,c]=box(t,[1 0],0); s=surfaceRun(g,f,c,[.1 0]);
verifyLessThan(t,s.frames(1,1,end),.1); verifyGreaterThan(t,s.frames(1,2,end),0);
verifyEqual(t,s.ledger.storage_m3,10*ones(height(s.ledger),1),'AbsTol',1e-12);
end
function testSymmetry(t)
[g,f,c]=box(t,[0 0 0;0 1 0;0 0 0],0);
initial=.1*g.Z; s=surfaceRun(g,f,c,initial);
verifyEqual(t,rot90(s.peak),s.peak,'AbsTol',1e-13);
end
function testBoundary(t)
[g,f,c]=box(t,0,0); c.boundary='free'; s=surfaceRun(g,f,c,.05);
verifyGreaterThan(t,s.ledger.out_m3(end),0);
verifyEqual(t,sum(s.ledger.out_m3ps.*s.ledger.dt_s)+s.ledger.storage_m3(end),5,'AbsTol',1e-12);
c.boundary='stage'; c.stage_m=1; s=surfaceRun(g,f,c,.05);
verifyEqual(t,s.frames(end),.05);
end
function testRoof(t)
[g,f,c]=box(t,zeros(3),60); g.buildingID(2,2)=1; g.buildingMask=g.buildingID>0;
% Preserve the original static allocation test independently of flat exchange.
c.routing='downhill';
s=surfaceRun(g,f,c);
verifyEqual(t,s.frames(2,2,end),0);
verifyEqual(t,s.frames(1,2,end),.00125,'AbsTol',1e-12);
verifyEqual(t,s.ledger.storage_m3(end),.9,'AbsTol',1e-12);
verifyEqual(t,s.ledger.roof_m3(end),.1,'AbsTol',1e-12);
end
function testRoofWithMixing(t)
[g,f,c]=box(t,zeros(3),60); g.buildingID(2,2)=1; g.buildingMask=g.buildingID>0;
s=surfaceRun(g,f,c);
% Edge-centre versus corner difference follows d_next = 0.5*(d+extra).
extra=0.001/60/4; d=extra*(1-0.5^60);
verifyEqual(t,s.frames(1,2,end),.001125+d/2,'AbsTol',1e-12);
verifyEqual(t,s.frames(1,1,end),.001125-d/2,'AbsTol',1e-12);
verifyEqual(t,s.ledger.storage_m3(end),.9,'AbsTol',1e-12);
end
function testRetry(t)
[g,f,c]=box(t,[1 0],10); c.dt_s=10;
s=surfaceRun(g,f,c,[.1 0]);
verifyGreaterThan(t,sum(s.ledger.rejected),0);
verifyLessThanOrEqual(t,max(s.ledger.CFL),c.cflLimit);
verifyEqual(t,s.ledger.rain_m3(end),200*10/60000,'AbsTol',1e-12);
verifyGreaterThanOrEqual(t,min(s.ledger.min_m),0);
end
function testDryWetTime(t)
[g,f,c]=box(t,0,60);c.threshold_m=.00051;
s=surfaceRun(g,f,c);verifyEqual(t,s.duration_s,30);
end
function testNonfinite(t)
[g,f,c]=box(t,0,1);
verifyError(t,@()surfaceRun(g,f,c,NaN),'Runoff:Initial');
verifyError(t,@()surfaceRun(g,f,c,-1),'Runoff:Initial');
c.boundary='unknown';verifyError(t,@()runoffMesh(g,c),'Runoff:Config');
end
function testFlowBranches(t)
h=[0;.00001;.2]; [q,p]=slopeFlux(h,5,1e5);
verifyEqual(t,q,min(5*h.^(5/3),1e5*h.^3));
verifyEqual(t,p(2:3),[3;5/3]);
end
function testReverseHead(t)
[g,~,c]=box(t,[.01 0],0); m=runoffMesh(g,c);
initial=[0;.10]; [old,~,~,~]=routeSurface(initial,m,c,1);
verifyEqual(t,old,[0;0]);
[dh,~,C,v]=routeReversible(initial,m,c,1);
verifyEqual(t,dh,[.01125;-.01125],'AbsTol',1e-14);
verifyLessThan(t,C,c.cflLimit); verifyLessThan(t,v(2,1),0);
end
function testEqualization(t)
[g,f,c]=box(t,[0 0],0);
s=surfaceRun(g,f,c,[.1 0]);
verifyEqual(t,s.frames(:,:,end),[.05 .05],'AbsTol',1e-8);
verifyEqual(t,s.ledger.storage_m3(end),10,'AbsTol',1e-12);
end
function testStageDrain(t)
[g,f,c]=box(t,0,0); c.boundary='stage'; c.stage_m=.02;
s=surfaceRun(g,f,c,.04);
verifyGreaterThanOrEqual(t,s.frames(end),.02);
verifyLessThan(t,s.frames(end),.04);
end
function testFlume(t)
a=flumeCheck(t.TestData.c,fullfile(t.TestData.root,'data','flume','kirstetter.csv'));
verifyLessThan(t,max(abs(a.earlySolution_s-a.model10_s)),.02);
verifyLessThan(t,max(abs(a.model_gps-a.balance_gps)),.001);
verifyEqual(t,height(a),12);
end
