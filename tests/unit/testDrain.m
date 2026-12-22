function tests=testDrain
tests=functiontests(localfunctions);
end
function setupOnce(t)
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
t.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'src','drainage')));
addpath(fullfile(root,'src','hydrology'));
[t0,f,c,d,~]=drainInputs(root); t.TestData.t=t0;t.TestData.f=f;t.TestData.c=c;t.TestData.d=d;
t.TestData.g=drainGraph(t0,d,c);
end
function testGraph(t)
g=t.TestData.g; verifyEqual(t,numel(g.i),25);verifyEqual(t,g.pump,1.6);
verifyTrue(t,all(g.Q>0));verifyTrue(t,all(g.sigma>0));verifyEqual(t,rank(full(g.B)),25);
end
function testGrateMonotone(t)
h=linspace(0,.2,30)';[q,qw,qo]=grateFlow(h,2,.3,.37,.67,9.81);
verifyTrue(t,all(diff(q)>=0));verifyTrue(t,all(q<=qw+1e-15));verifyTrue(t,all(q<=qo+1e-15));
end
function testDrainClosed(t)
[t0,~,c,d,~]=drainInputs(fileparts(fileparts(fileparts(mfilename('fullpath')))));
g=drainGraph(t0,d,c); g.pump=0; g.open=false(26,1); g.active=false(25,1); v=zeros(26,1);v(1)=2;
h=zeros(26,1); [h2,v2,on,b]=drainStep(h,v,false,g,1);
verifyEqual(t,h2,h);verifyEqual(t,v2,v);verifyEqual(t,on,false);verifyEqual(t,sum(b.x),0);
end
function testPumpHysteresis(t)
[t0,~,c,d,~]=drainInputs(fileparts(fileparts(fileparts(mfilename('fullpath')))));
g=drainGraph(t0,d,c);h=zeros(26,1);v=zeros(26,1);v(26)=g.on;
[~,v2,on,~]=drainStep(h,v,false,g,1);verifyTrue(t,on);verifyLessThanOrEqual(t,v2(26),g.on-g.pump+1e-10);
v2(26)=g.off/2;[~,~,on2,~]=drainStep(h,v2,on,g,1);verifyFalse(t,on2);
end
function testOverflow(t)
[t0,~,c,d,~]=drainInputs(fileparts(fileparts(fileparts(mfilename('fullpath')))));
g=drainGraph(t0,d,c);h=zeros(26,1);v=g.cap*.99;h(:)=.1;
[~,v2,~,b]=drainStep(h,v,false,g,1);
verifyTrue(t,all(v2<=g.cap));verifyGreaterThan(t,sum(b.y),0);
end
function testPipeCapacity(t)
[t0,~,c,d,~]=drainInputs(fileparts(fileparts(fileparts(mfilename('fullpath')))));
g=drainGraph(t0,d,c);h=zeros(26,1);v=zeros(26,1);v(1)=g.cap(1);
[~,v2,~,b]=drainStep(h,v,false,g,1);verifyLessThanOrEqual(t,max(abs(b.q)),max(g.Q));verifyTrue(t,all(b.head.*b.q>=0));
end
function testBench(t)
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));d=jsondecode(fileread(fullfile(root,'config','drain.json')));
[T,coef]=drainBench(fullfile(root,'data','drain','rubinato_S1.csv'),d);
verifyTrue(t,isfinite(coef));verifyLessThan(t,mean(abs(T.residual_Lps(~T.fit))),.25);
end
