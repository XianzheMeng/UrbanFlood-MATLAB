function verify_decision(out)
%VERIFY_DECISION Verify sealed files, then replay numeric outputs without UI.
root=fileparts(mfilename('fullpath'));old=path;restore=onCleanup(@()path(old));
for d=["people","evacuation","hydrology","optimization","llm"],addpath(fullfile(root,'src',d));end
H=readtable(fullfile(out,'sha256.csv'),'TextType','string');
for i=1:height(H)
    assert(strcmp(shaRain(fullfile(root,H.file(i))),H.sha256(i)),'Decision:Mismatch','%s',H.file(i));
end
m=jsondecode(fileread(fullfile(out,'run.json')));
assert(strcmp(m.configHash,shaRain(fullfile(root,'config','decision.json'))));
tests=readtable(fullfile(out,'tests.csv'));assert(all(tests.passed==1)&&height(tests)==m.tests);
D=decisionInputs(root);assert(D.version==string(m.state));
tmp=matlab.unittest.fixtures.TemporaryFolderFixture;setup(tmp);clean=onCleanup(@()teardown(tmp));
s=DecisionSession(D,fullfile(tmp.Folder,'check'),"TEST");[r,C]=decisionDemo(s,D.cfg);
log=readlines(fullfile(out,'demo','tools.jsonl'),'Encoding','UTF-8','EmptyLineRule','skip');
assert(numel(log)==numel(r)&&m.calls==numel(r)&&m.gptSessions==0);
a=load(fullfile(out,'demo.mat'));assert(isequal(C,a.C));
for i=1:numel(r)
    v=jsondecode(log(i));
    assert(string(v.request)==r(i).request&&string(v.version)==s.version&&string(v.tool)==r(i).tool&&...
        string(v.code)=="OK"&&string(v.kind)==r(i).kind&&v.elapsed_ms>=0);
    assert(isequal(v,jsondecode(jsonencode(a.rec(i)))));
    if isfield(v.data,'file')
        assert(strcmp(shaRain(fullfile(out,'demo',v.data.file)),v.data.sha256));continue
    end
    x=jsondecode(jsonencode(r(i).data));y=v.data;
    if isfield(x,'proposal')
        assert(isempty(x.proposal)==isempty(y.proposal));x=rmfield(x,'proposal');y=rmfield(y,'proposal');
    end
    assert(isequal(x,y),'Decision:Replay','Request %d changed',i);
end
B=readtable(fullfile(out,'test_branches.csv'),'TextType','string');
for i=1:height(B)
    p=DecisionSession(D,fullfile(tmp.Folder,"branch"+i),"TEST");
    q=p.call("validatePlan",struct('plan',B.plan(i)),p.version);
    a=p.review(q.data.proposal,p.version,"APPROVE");z=a.branch;
    assert(z.newArrivals==B.newArrivals(i)&&z.entries==B.entries(i)&&abs(z.riskIncrement_weightedPersonMin-B.riskIncrement_weightedPersonMin(i))<1e-7);
end
[T,W]=decisionRainCheck(root,D.cfg);assert(height(W)==574&&height(T)==2);
U=readtable(fullfile(out,'rain_check.csv'));assert(max(abs(U{:,:}-T{:,:}),[],'all')<1e-9);
fprintf('VERIFIED %s | %d files | %d tool calls | %d probes | %d branches | %d tests | GPT n=0\n',...
    m.run,height(H),numel(r),height(C),height(B),height(tests));
end


