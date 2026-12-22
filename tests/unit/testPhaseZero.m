function tests = testPhaseZero
% Phase 0 contract tests. No physics, agents or numerical claims here.
tests = functiontests(localfunctions);
end

function setupOnce(t)
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
t.applyFixture(matlab.unittest.fixtures.PathFixture(root));
t.TestData.ctx = init_project();
end

function testMandatoryPaths(t)
ctx = t.TestData.ctx;
groups = ["config","app","scripts","logs","reports/phase0", ...
    "data/"+["terrain","roads","buildings","drainage","shelters","scenarios"], ...
    "src/"+["city","hydrology","drainage","roads","people","evacuation", ...
    "optimization","llm","simulation","visualization"], ...
    "tinygpt/"+["tokenizer","model","training","inference","evaluation"], ...
    "tests/"+["unit","integration","physics","regression"], ...
    "experiments/"+["scenarios","results"],"reports/"+["figures","tables"]];
verifyTrue(t,all(isfolder(fullfile(ctx.root,groups))));
verifyEqual(t,ctx.metadata.directoryCount,numel(groups));
end

function testUnitsAndScope(t)
c = t.TestData.ctx.config;
verifyEqual(t,c.phase,0);
verifyFalse(t,c.externalGPT || c.simulationEnabled);
u = c.units;
verifyEqual(t,{u.length,u.time,u.rainIntensity,u.volume,u.discharge,u.speed,u.population}, ...
    {'m','s','mm/h','m^3','m^3/s','m/s','person'});
end

function testRunMetadata(t)
ctx = t.TestData.ctx;
m = jsondecode(fileread(fullfile(ctx.runDir,'environment.json')));
verifyEqual(t,m.version,version);
verifyEqual(t,m.runID,ctx.metadata.runID);
verifyEqual(t,fullfile(ctx.root,strrep(m.relativePath,'/',filesep)),ctx.runDir);
verifyTrue(t,m.baseLicense);
verifyGreaterThan(t,m.elapsedBeforeLog_s,0);
end

function testProductList(t)
ctx = t.TestData.ctx;
p = readtable(fullfile(ctx.runDir,'products.csv'),'TextType','string');
verifyEqual(t,height(p),ctx.metadata.productCount);
verifyTrue(t,any(p.Name=="MATLAB"));
end

function testSnapshot(t)
ctx = t.TestData.ctx;
snap = fileread(fullfile(ctx.runDir,'project.json'));
verifyEqual(t,snap,fileread(fullfile(ctx.root,'config','project.json')));
verifyEqual(t,jsondecode(snap),ctx.config);
verifyMatches(t,ctx.metadata.configSHA256,'^[a-f0-9]{64}$');
end

function testRepeatAndIsolation(t)
ctx = t.TestData.ctx;
old = fileread(fullfile(ctx.runDir,'environment.json'));
before = rng;
next = init_project();
after = rng;
verifyEqual(t,before,after);
verifyNotEqual(t,ctx.runDir,next.runDir);
verifyEqual(t,old,fileread(fullfile(ctx.runDir,'environment.json')));
verifyEqual(t,ctx.metadata.configSHA256,next.metadata.configSHA256);
verifyEqual(t,rand(ctx.stream,1,16),rand(next.stream,1,16));
end

function testFigureRegister(t)
root = t.TestData.ctx.root;
f = readtable(fullfile(root,'reports','figure_manifest.csv'),'TextType','string');
verifyEqual(t,str2double(string(f.figure_id)),(1:62)');
verifyTrue(t,all(f.status=="NOT IMPLEMENTED"));
verifyFalse(t,any(ismissing(f.acceptance) | ismissing(f.implementation)));
verifyTrue(t,all(ismissing(f.image_file)) && all(ismissing(f.source_run_id)));
end

function testNoSimulationArtifacts(t)
root = t.TestData.ctx.root;
for dirName = ["reports/figures","experiments/results"]
    items = dir(fullfile(root,dirName));
    verifyEmpty(t,items(~[items.isdir]));
end
end
