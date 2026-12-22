function tests=testRain
tests=functiontests(localfunctions);
end
function setupOnce(t)
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
t.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'src','hydrology')));
cfg=jsondecode(fileread(fullfile(root,'config','rain.json')));
city=load(fullfile(root,'reports','phase1',cfg.cityRun,'city.mat'),'s');
t.TestData.cfg=cfg; t.TestData.grid=city.s.terrain; t.TestData.root=root;
t.TestData.f=buildRain(cfg.scenarios(4),cfg,city.s.terrain);
end
function testUnits(t)
p=rainProfile([0 60 1 1]);
verifyEqual(t,rainDepth(p,0,3600)/1000*1e6,1000,'AbsTol',1e-10);
verifyEqual(t,rainDepth(p,0,1)/1000,1/3600000,'AbsTol',1e-20);
end
function testZero(t)
p=rainProfile([0 60 0 0]);
[r,d]=rainAt(p,[-1 0 2 3600 3700]); verifyEqual(t,[r d],zeros(1,10));
end
function testBreak(t)
p=rainProfile([0 20 12 12;20 50 42 42]);
verifyEqual(t,rainAt(p,60*[19 20 50]),[12 42 0]);
verifyEqual(t,rainDepth(p,19*60,21*60),0.9,'AbsTol',1e-12);
verifyEqual(t,rainDepth(p,-10,5000),25,'AbsTol',1e-12);
end
function testTriangle(t)
p=rainProfile([0 24 0 60;24 60 60 0]);
[r,d]=rainAt(p,60*[0 12 24 60 120]);
verifyEqual(t,r,[0 30 60 0 0],'AbsTol',1e-12);
verifyEqual(t,d,[0 3 12 30 30],'AbsTol',1e-12);
end
function testTwoPeaks(t)
p=rainProfile(t.TestData.cfg.scenarios(3).profile);
verifyEqual(t,p.peak_s,[600;2400]);
verifyEqual(t,rainAt(p,1440),0);
verifyEqual(t,p.total_mm,30,'AbsTol',1e-12);
end
function testEditor(t)
a=table(10,20,2,4,'VariableNames',{'start_min','end_min','left_mmph','right_mmph'});
verifyEqual(t,rainProfile(a),rainProfile([10 20 2 4]));
verifyError(t,@()rainProfile(a(:,1:3)),'Rain:Schema');
verifyError(t,@()rainProfile([0 1 -1 0]),'Rain:Values');
verifyError(t,@()rainProfile([0 1 1 NaN]),'Rain:Values');
verifyError(t,@()rainProfile([0 1 1 2;2 3 2 1]),'Rain:Time');
verifyError(t,@()rainProfile([0 2 1 2;1 4 1 0]),'Rain:Time');
end
function testReverse(t)
f=t.TestData.f;
verifyError(t,@()rainGrid(f,2,1),'Rain:Bounds');
verifyError(t,@()rainDepth(f.p,2,1),'Rain:Bounds');
verifyEqual(t,rainGrid(f,9,9),zeros(f.shape));
end
function testIndependentIntegral(t)
cfg=t.TestData.cfg;
for a=cfg.scenarios(:)'
    p=rainProfile(a.profile);
    numerical=integral(@(s)rainAt(p,s)/3600,p.a(1),p.b(end),...
        'Waypoints',p.b(1:end-1),'AbsTol',1e-12,'RelTol',1e-12);
    verifyEqual(t,numerical,a.total_mm,'AbsTol',cfg.precision.depth_mm);
end
end
function testConservation(t)
f=t.TestData.f;
for s=[-1 0 37 403 1440 1777 3600 7200]
    a=rainGrid(f,s);
    verifyGreaterThanOrEqual(t,min(a,[],'all'),0);
    verifyEqual(t,mean(a,'all'),rainAt(f.p,s),'AbsTol',1e-9);
end
verifyEqual(t,sum(rainGrid(f,-1,5000),'all')*f.cell_m2/1000,30000,'AbsTol',1e-6);
end
function testArbitrarySteps(t)
f=t.TestData.f;
times=[-10 0 5 121.5 365 1487.2 2867 3601 5000];
d=zeros(f.shape);
for k=2:numel(times)
    d=d+rainGrid(f,times(k-1),times(k));
end
verifyEqual(t,d,rainGrid(f,times(1),times(end)),'AbsTol',1e-9);
end
function testUniform(t)
c=t.TestData.cfg;
f=buildRain(c.scenarios(2),c,t.TestData.grid);
verifyEqual(t,rainGrid(f,1440),60*ones(f.shape));
verifyEqual(t,rainGrid(f,0,7200),30*ones(f.shape),'AbsTol',1e-12);
verifyGreaterThan(t,std(rainGrid(t.TestData.f,0,3600),0,'all'),1);
end
function testReproducible(t)
c=t.TestData.cfg; a=c.scenarios(4); before=rng;
f=buildRain(a,c,t.TestData.grid); verifyEqual(t,f,t.TestData.f);
a.seed=a.seed+1; g=buildRain(a,c,t.TestData.grid);
verifyNotEqual(t,f.offset_m,g.offset_m); verifyEqual(t,rng,before);
end
function testInvalidConfig(t)
c=t.TestData.cfg;a=c.scenarios(4);a.peak_mmph=13;
verifyError(t,@()buildRain(a,c,t.TestData.grid),'Rain:Contract');
c.spatial.clouds(1,5)=0;
verifyError(t,@()buildRain(c.scenarios(4),c,t.TestData.grid),'Rain:Clouds');
end
function testGauges(t)
cfg=t.TestData.cfg;
[a,b]=gaugeAudit(fullfile(t.TestData.root,'data','rain_obs','utc72'),cfg.compare);
verifyEqual(t,height(a),cfg.compare.hours*numel(cfg.compare.stations));
verifyTrue(t,all(a.status=="PASS") && all(a.valid5min==12));
verifyEqual(t,b.matched5minSum_mm,b.matchedHourlySum_mm,'AbsTol',cfg.precision.depth_mm);
verifyTrue(t,all(b.matchedHourlySum_mm>0));
end
function testReplay(t)
cfg=t.TestData.cfg;
[pairs,~,editor]=gaugeAudit(fullfile(t.TestData.root,'data','rain_obs','utc72'),cfg.compare);
for id=cfg.compare.stations(:)'
    p=rainProfile(editor(editor.WBAN==id,:));
    bounds=(0:cfg.compare.hours)'*3600;
    reconstructed=rainDepth(p,bounds(1:end-1),bounds(2:end));
    verifyEqual(t,reconstructed,pairs.hourly_mm(pairs.WBAN==id),'AbsTol',cfg.compare.tolerance_mm);
end
end
function testCumulativeGap(t)
% Piecewise quadratic difference peaks at t=456/13 min on [24,40].
c=t.TestData.cfg;
p=rainProfile(c.scenarios(2).profile); q=rainProfile(c.scenarios(3).profile);
a=60*456/13;
verifyEqual(t,rainAt(p,a),rainAt(q,a),'AbsTol',1e-10);
verifyEqual(t,rainDepth(p,0,a)-rainDepth(q,0,a),72/13,'AbsTol',1e-10);
end
function testMissing(t)
% Change only the temporary copy. A missing gauge must never turn into a dry hour.
tmp=t.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
folder=fullfile(tmp.Folder,'obs');
copyfile(fullfile(t.TestData.root,'data','rain_obs','utc72'),folder);
src=fullfile(folder,'sources.csv');
T=readtable(src,'TextType','string','ReadVariableNames',true,'Delimiter',',');
[~,name,ext]=fileparts(T.url(1)); file=fullfile(folder,name+ext);
raw=readlines(file,'EmptyLineRule','skip');
raw(1)=extractBefore(raw(1),66)+"-9999.0"+extractAfter(raw(1),72); writelines(raw,file);
cfg=t.TestData.cfg;
verifyError(t,@()gaugeAudit(folder,cfg.compare),'Rain:Checksum');
T.subsetHash(1)=string(shaRain(file)); writetable(T,src);
[a,b]=gaugeAudit(folder,cfg.compare);
verifyEqual(t,a.status(1),"MISSING"); verifyTrue(t,isnan(a.reconstructed_mm(1)));
verifyEqual(t,b.missingHours(1),1);
end
