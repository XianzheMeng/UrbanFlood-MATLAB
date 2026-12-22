function result=tiny_demo(prompt,temperature,seed,out)
%TINY_DEMO Local teaching model. It never calls the decision controller.
root=fileparts(mfilename('fullpath'));old=path;restore=onCleanup(@()path(old));addpath(genpath(fullfile(root,'tinygpt')));
if nargin<4,out=fullfile(root,'reports','phase11','T11_20261218_161450_840');end
if nargin<1,prompt="模拟记录：";end
if nargin<2,temperature=.9;end
if nargin<3,seed=25130;end
a=load(fullfile(out,'d64_s25111','final.mat'));D=tinyCorpus(a.c);assert(isequal(D.vocab,a.vocab));
[text,ids,stop]=tinyGenerate(a.P,D,a.c,prompt,temperature,seed,a.c.limit);
result=struct('source',"模型输出，非仿真事实",'prompt',prompt,'generated',text,'temperature',temperature,...
    'seed',seed,'stop',stop,'ids',ids);
disp(result.source+" | "+string(prompt)+text)
end
