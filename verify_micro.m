function verify_micro(parent,src)
%VERIFY_MICRO Check integrity, recompute every error and rerun selected windows.
root=fileparts(mfilename('fullpath'));old=path;cleanup=onCleanup(@()path(old));
for d=["evacuation","people","hydrology","llm","optimization"],addpath(fullfile(root,'src',d));end
m=jsondecode(fileread(fullfile(src,'run.json')));p=jsondecode(fileread(fullfile(parent,'run.json')));
assert(strcmp(m.parent,p.run)&&strcmp(m.configHash,p.configHash));
assert(strcmp(m.source,shaRain(fullfile(root,'decision_micro.m'))));
assert(strcmp(m.engine,shaRain(fullfile(root,'src','llm','decisionMicroForecast.m'))));
assert(strcmp(m.windows,shaRain(fullfile(src,'windows.csv')))&&strcmp(m.summary,shaRain(fullfile(src,'summary.csv'))));
T=readtable(fullfile(src,'windows.csv'));B=readtable(fullfile(src,'summary.csv'),'TextType','string');
A=readtable(fullfile(parent,'retrospective.csv'));
assert(isequal(T.minute,(0:110)')&&isequal(T.group,A.forecast)&&isequal(T.simulation,A.simulation));
assert(isequal(T.groupError,T.group-T.simulation)&&isequal(T.microError,T.micro-T.simulation));
for i=1:height(B)
    keep=B.subset(i)=="all"|mod(T.minute,10)==0;v=T.(B.model(i))(keep);
    y=[numel(v) mean(v) mean(abs(v)) sqrt(mean(v.^2)) max(abs(v))];
    assert(max(abs(B{i,3:end}-y))<1e-8);
end
D=decisionInputs(root);
for k=[1 18 29 31 111]
    assert(decisionMicroForecast(D,k)==T.micro(k));
end
fprintf('VERIFIED %s | 111 windows | 12 disjoint | 5 micro replays\n',m.run);
end
