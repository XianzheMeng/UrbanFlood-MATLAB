function verify_tiny(out,repeat)
%VERIFY_TINY Recompute archived outputs. Optional complete primary-model replay.
if nargin<2,repeat=false;end
root=fileparts(mfilename('fullpath'));old=path;restore=onCleanup(@()path(old));
addpath(genpath(fullfile(root,'tinygpt')),fullfile(root,'src','hydrology'));
meta=jsondecode(fileread(fullfile(out,'run.json')));c=jsondecode(fileread(fullfile(out,'tiny.json')));
assert(strcmp(shaRain(fullfile(out,'tiny.json')),meta.configHash));
assert(strcmp(shaRain(fullfile(out,'corpus.csv')),meta.corpusHash));
data=load(fullfile(out,'data.mat'));D=tinyCorpus(c);assert(isequal(D,data.D)&&isequal(tinyOrder(c,D),data.order));
G=tinyChecks(c,D);assert(height(G)==42);
tests=readtable(fullfile(out,'tests.csv'));assert(height(tests)>=166&&all(tests.passed==1));
R=readtable(fullfile(out,'metrics.csv'),'TextType','string');assert(height(R)==12&&numel(unique(R.id))==12);
timing=readmatrix(fullfile(out,'timings_ms.csv'));
for i=1:height(R)
    p=fullfile(out,R.id(i));a=load(fullfile(p,'final.mat'));assert(isequal(a.initial,tinyInit(c,D.V,a.d,a.seed)));
    assert(isequal(a.order,data.order)&&isequal(a.vocab,D.vocab)&&a.c.diagonal==R.diagonal(i));
    steps=readtable(fullfile(p,'steps.csv'));assert(sum(steps.tokens)==R.tokens(i)&&a.step==height(steps));
    assert(abs(median(timing(i,:))-R.inference_ms(i))<1e-9);
    q=tinyEval(a.P,D,D.validation,a.c);r=tinyEval(a.P,D,D.test,a.c);
    assert(max(abs([q(1:3) r(1:3)]-R{i,{'valLoss','valPPL','valAccuracy','testLoss','testPPL','testAcc'}}))<1e-9);
    C=readtable(fullfile(p,'curve.csv'));assert(max(abs(exp(C.valLoss)-C.valPPL))<1e-9&&abs(C.valLoss(end)-q(1))<1e-10);
end
p=fullfile(out,'d64_s25111');a=load(fullfile(p,'final.mat'));S=tinySamples(a,D);
U=readtable(fullfile(out,'samples.csv'),'TextType','string','Encoding','UTF-8');
U.text(ismissing(U.text))="";assert(isequal(S.text,U.text)&&all(U.source=="模型输出，非仿真事实"));
W=readtable(fullfile(out,'extended_samples.csv'),'Delimiter',',','ReadVariableNames',true,'VariableNamingRule','preserve','TextType','string','Encoding','UTF-8');
assert(height(W)==48&&all(W.longStop=="EOS")&&nnz(W.trainMatch)==6);
for i=1:height(W)
    [txt,~,stop]=tinyGenerate(a.P,D,c,W.prompt(i),W.temp(i),W.seed(i),64);
    assert(txt==W.long(i)&&stop==W.longStop(i)&&startsWith(txt,W.text(i)));
    assert(any(D.raw.text(D.train)==W.prompt(i)+txt)==logical(W.trainMatch(i)));
end
Z=load(fullfile(out,'attention.mat'));[~,~,z]=tinyNet(a.P,D.X(1:14,D.validation(1)),[],c,false);
assert(max(abs(z.attention-Z.attention),[],'all')<1e-10&&isequal(Z.mask,z.mask));
assert(all(Z.attention(repmat(Z.mask,1,1,c.heads))==0));
E=readtable(fullfile(out,'errors.csv'));A=tinyErrors(a.P,D,c);assert(max(abs(E{:,2:4}-A{:,2:4}),[],'all')<1e-9);
B=readtable(fullfile(out,'baseline.csv'));assert(abs(B.loss(3)-R.testLoss(1))<1e-10);
J=readtable(fullfile(out,'replay.csv'));assert(height(J)==2&&max(J.maxWeightError)<c.repeatTolerance&&max(J.maxLossError)<c.repeatTolerance);
if repeat,disp(tinyReplay(p,D,"full"));disp(tinyReplay(p,D,"resume"));end
for k=49:53,assert(isfile(fullfile(out,"F"+k+".pdf"))&&isfile(fullfile(out,"F"+k+".png")));end
fprintf('VERIFIED %s | %d tests | 42 derivatives | 12 models | %d samples | 5 figures\n',meta.run,height(tests),height(S));
end


