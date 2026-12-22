function [t,f,c,previous,w]=waveInputs(root)
%WAVEINPUTS Pin the exact upstream geometry, rain, observed data and control.
w=jsondecode(fileread(fullfile(root,'config','wave.json')));
dir3=fullfile(root,'reports','phase3',w.parent);
p=jsondecode(fileread(fullfile(dir3,'run.json')));
src=fullfile(dir3,'surface.mat'); cfg=fullfile(dir3,'surface.json');
rain=fullfile(root,'reports','phase2',p.parent,'rain.mat');
assert(strcmp(shaRain(src),p.dataHash) && strcmp(shaRain(cfg),p.configHash) && ...
    strcmp(shaRain(rain),p.rainHash) && strcmp(shaRain(fullfile(root,'data','flume','kirstetter.csv')),p.flumeHash),...
    'Wave:Parent','Upstream data mismatch.');
a=load(src,'focus','city'); t=a.city.terrain; previous=a.focus;
c=jsondecode(fileread(cfg)); c.version=w.version;
c.explicitEdge=w.explicitEdge; c.solveTol_m=w.solveTol_m; c.slopeFloor=w.slopeFloor;
b=load(rain,'result'); f=b.result.fields{find(b.result.stats.id=="S04",1)};
assert(f.spec.seed==w.seed && f.p.total_mm==30,'Wave:Scenario','Wrong storm.');
end
