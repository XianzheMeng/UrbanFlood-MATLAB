function tests=testWave
tests=functiontests(localfunctions);
end
function setupOnce(t)
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
t.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'src','hydrology')));
c=jsondecode(fileread(fullfile(root,'config','surface.json')));
w=jsondecode(fileread(fullfile(root,'config','wave.json')));
c.explicitEdge=w.explicitEdge; c.slopeFloor=w.slopeFloor; c.solveTol_m=w.solveTol_m;
c.end_s=10; c.frame_s=5; c.boundary='closed'; c.vector_min=0;
t.TestData.c=c;
end
function testDry(t)
[g,f]=waveBox(zeros(3),10,10,0,.02); s=waveRun(g,f,t.TestData.c);
verifyEqual(t,s.peak,zeros(3)); verifyEqual(t,s.vector.u,zeros(3));
end
function testRain(t)
[g,f]=waveBox(0,10,10,36,.02); s=waveRun(g,f,t.TestData.c);
verifyEqual(t,s.peak,1e-4,'AbsTol',1e-14);
end
function testLake(t)
z=[.25 .125 0;.5 .375 .25];
[g,f]=waveBox(z,10,10,0,.02); s=waveRun(g,f,t.TestData.c,.5-z);
verifyEqual(t,s.frames(:,:,end),.5-z,'AbsTol',1e-14);
end
function testDryBarrier(t)
[g,f]=waveBox([0 1 0],10,10,0,.02); s=waveRun(g,f,t.TestData.c,[.7 0 0]);
verifyEqual(t,s.peak,[.7 0 0]);
end
function testBackflow(t)
[g,f]=waveBox([.01 0],10,10,0,.02); s=waveRun(g,f,t.TestData.c,[0 .1]);
verifyGreaterThan(t,s.peak(1),0); verifyLessThan(t,max(abs(s.ledger.residual_m3)),1e-12);
end
function testEnergy(t)
[g,f]=waveBox(zeros(5),5,5,0,.025); h=zeros(5); h(3,3)=.22;
s=waveRun(g,f,t.TestData.c,h);
verifyLessThanOrEqual(t,max(diff(s.ledger.potential_m4)),1e-12);
verifyGreaterThanOrEqual(t,min(s.frames,[],'all'),0);
verifyEqual(t,s.frames(:,:,end),rot90(s.frames(:,:,end)),'AbsTol',1e-12);
end
function testImplicit(t)
[g,~]=waveBox([0 0],10,10,0,.025); c=t.TestData.c; m=waveMesh(g,c);
h=[.25001;.25]; [a,d]=waveTransfer(h,m,c,1);
k=h(1)^(5/3)/(.025*sqrt(c.slopeFloor));
verifyEqual(t,d.stiff,1); verifyEqual(t,a(1)-a(2),(h(1)-h(2))/(1+2*k/100),'AbsTol',1e-14);
end
function testViscous(t)
[g,~]=waveBox([.01 0],1,1,0,.025); c=t.TestData.c;
[~,~,v]=waveTransfer([1;1]*1e-4,waveMesh(g,c),c,0);
verifyEqual(t,v.flux,c.gravity_mps2*.01*1e-12/(3*c.nu_m2ps),'RelTol',1e-12);
end
function testManning(t)
[g,~]=waveBox([.01 0],1,1,0,.025); c=t.TestData.c;
[~,~,v]=waveTransfer([.1;.1],waveMesh(g,c),c,0);
verifyEqual(t,v.flux,.1^(5/3)*sqrt(.01)/.025,'RelTol',1e-12);
end
function testDiagonal(t)
[x,y]=meshgrid(1:5); [g,~]=waveBox(.01*(x+y),1,1,0,.025);
c=t.TestData.c; [~,~,v]=waveTransfer(.1*ones(25,1),waveMesh(g,c),c,0);
verifyEqual(t,v.u(3,3),v.v(3,3),'AbsTol',1e-13);
verifyEqual(t,hypot(v.u(3,3),v.v(3,3)),.1^(2/3)*sqrt(.01*sqrt(2))/.025,'RelTol',1e-12);
end
function testOutlet(t)
[g,f]=waveBox(0,10,10,0,.025); c=t.TestData.c; c.boundary='free';
s=waveRun(g,f,c,.05); verifyGreaterThan(t,s.ledger.out_m3(end),0);
verifyEqual(t,s.ledger.out_m3(end)+s.ledger.storage_m3(end),5,'AbsTol',1e-12);
end
function testStage(t)
[g,f]=waveBox(0,10,10,0,.025); c=t.TestData.c; c.boundary='stage'; c.stage_m=.06;
s=waveRun(g,f,c,.05); verifyEqual(t,s.ledger.out_m3(end),0);
end
function testReject(t)
[g,f]=waveBox(0,10,10,0,.025); c=t.TestData.c;
c.boundary='free'; c.outletSlope=.05; c.dt_s=5;
s=waveRun(g,f,c,.2); verifyGreaterThan(t,sum(s.ledger.rejected),0);
verifyLessThanOrEqual(t,max(s.ledger.CFL),c.cflLimit);
end
function testRefuse(t)
[g,f]=waveBox(0,10,10,0,.025); c=t.TestData.c;
c.boundary='free'; c.outletSlope=.05; c.dt_s=5; c.minStep_s=4;
verifyError(t,@()waveRun(g,f,c,.2),'Wave:Step');
end
function testFlatPotential(t)
[g,~]=waveBox([0 0],1,1,0,.025); c=t.TestData.c; m=waveMesh(g,c);
[~,~,v]=waveTransfer([3;1]*1e-4,m,c,0);
verifyEqual(t,v.flux,m.visc*((3e-4)^4-(1e-4)^4)/4,'RelTol',1e-12);
end
function testFlatDryFront(t)
[g,~]=waveBox([0 0],1,1,0,.025); c=t.TestData.c; m=waveMesh(g,c);
[~,~,v]=waveTransfer([1e-4;0],m,c,0);
c.flatDonor=true; [~,~,old]=waveTransfer([1e-4;0],m,c,0);
verifyEqual(t,old.flux,4*v.flux,'RelTol',1e-12);
end
function testInvalid(t)
[g,f]=waveBox(0,10,10,0,.025);
verifyError(t,@()waveRun(g,f,t.TestData.c,NaN),'Wave:Initial');
end
function testInfiltration(t)
[g,f]=waveBox(0,10,10,1,.025); g.landUse=1; g.infiltration=18;
s=waveRun(g,f,t.TestData.c); verifyEqual(t,s.peak,0);
end
