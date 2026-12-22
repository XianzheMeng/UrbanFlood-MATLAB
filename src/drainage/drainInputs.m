function [city,f,c,d,base]=drainInputs(root)
%DRAININPUTS Validate archived parents before reading their physical fields.
d=jsondecode(fileread(fullfile(root,'config','drain.json')));
p=fullfile(root,'reports','phase4',d.parent);
q=fullfile(root,'reports','phase1',d.city);
meta=jsondecode(fileread(fullfile(p,'run.json')));
m=jsondecode(fileread(fullfile(q,'run.json')));
assert(strcmp(shaRain(fullfile(q,'city.mat')),m.dataHash) && ...
    strcmp(shaRain(fullfile(p,'wave.mat')),meta.dataHash) && ...
    strcmp(shaRain(fullfile(root,'config','wave.json')),meta.configHash),'Drain:Hash','Input changed.');
a=load(fullfile(q,'city.mat'),'s'); city=a.s;
[t,f,c]=waveInputs(root); w=load(fullfile(p,'wave.mat'),'focus'); base=w.focus;
assert(isequaln(t,city.terrain) && isequaln(base.cfg,c) && f.spec.seed==d.seed,'Drain:Parent','Wrong parent.');
c.version=d.version;
end
