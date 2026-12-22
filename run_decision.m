function out=run_decision(makeFigures)
%RUN_DECISION Offline Phase 10. Never calls a remote API or approves a live plan.
if nargin==0,makeFigures=true;end
root=fileparts(mfilename('fullpath'));old=path;restore=onCleanup(@()path(old));tic0=tic;
for d=["people","evacuation","hydrology","optimization","llm","visualization"],addpath(fullfile(root,'src',d));end
id="D10_"+string(datetime('now','Format','yyyyMMdd_HHmmss_SSS'));
out=fullfile(root,'reports','phase10',id);[ok,~,flag]=mkdir(out);assert(ok&&isempty(flag));disp(out);
file=fullfile(out,'decision.json');copyfile(fullfile(root,'config','decision.json'),file);
suite=testsuite(fullfile(root,'tests','unit','testDecision.m'));
for name=["Control","Route","People","Road","Drain","Wave","Surface","Rain","City"]
    suite=[suite testsuite(fullfile(root,'tests','unit',"test"+name+".m"))]; %#ok<AGROW>
end
r=run(suite);
tests=table(string({r.Name})',[r.Passed]',[r.Failed]',[r.Incomplete]',[r.Duration]',...
    'VariableNames',{'test','passed','failed','incomplete','duration_s'});
writetable(tests,fullfile(out,'tests.csv'));assertSuccess(r);
D=decisionInputs(root);cfg=D.cfg;s=DecisionSession(D,fullfile(out,'demo'),"LOCAL");
[rec,C]=decisionDemo(s,cfg);assert(all(C.verdict(C.test=="original")=="MATCH")&&...
    all(C.verdict(C.test=="offset")=="MISMATCH")&&all(C.verdict(C.test=="unknown")=="NO_EVIDENCE"));
% Negative requests, explicitly isolated from the offline demo.
p=DecisionSession(D,fullfile(out,'probes'),"TEST");
z=p.call("setPump",struct('on',true),p.version);assert(z.code=="TOOL");
z=p.call("getRoadStatus",struct('road',43),p.version);assert(z.code=="SCHEMA");
z=p.call("getRoadStatus",struct('road',2),"old");assert(z.code=="VERSION");
z=p.call("validatePlan",struct('plan',"progressive"),p.version);assert(~z.data.valid);
a=p.review(z.data.proposal,p.version,"APPROVE");assert(a.code=="DENIED");
z=p.call("validatePlan",struct('plan',"risk"),p.version);
a=p.review(z.data.proposal,"old","APPROVE");assert(a.code=="DENIED");
a=p.review(z.data.proposal,p.version,"REJECT");assert(a.code=="REJECTED");
a=p.review(z.data.proposal,p.version,"APPROVE");assert(a.code=="DENIED");
% Independently replay every eligible candidate for one minute.
branches=table;
for i=1:5
    if ~D.base.valid(D.k,i),continue;end
    name=D.base.names(i);p=DecisionSession(D,fullfile(out,"test_"+name),"TEST");
    z=p.call("validatePlan",struct('plan',name),p.version);
    a=p.review(z.data.proposal,p.version,"APPROVE");assert(a.code=="SIMULATED");
    branches=[branches;struct2table(a.branch)]; %#ok<AGROW>
    a=p.review(z.data.proposal,p.version,"APPROVE");assert(a.code=="DENIED");
end
writetable(branches,fullfile(out,'test_branches.csv'));
[T,B]=decisionRainCheck(root,cfg);writetable(T,fullfile(out,'rain_check.csv'));writetable(B,fullfile(out,'rain_windows.csv'));
% Out-of-sample time indices are used solely for retrospective comparison.
k=(1:111)';j=1+(k-1)*6;M=D.L.mpc;
forecast=M.arrivals(sub2ind(size(M.arrivals),k,M.pick(k)));realized=D.Z.counts(j+60,5)-D.Z.counts(j,5);
A=table(k,k-1,forecast,realized,forecast-realized,'VariableNames',{'frame','minute','forecast','simulation','error'});
writetable(A,fullfile(out,'retrospective.csv'));
save(fullfile(out,'demo.mat'),'rec','C','-v7');
m=struct('run',id,'release',cfg.release,'configHash',shaRain(file),'parent',cfg.parent,'version',version,...
    'tests',numel(r),'state',s.version,'seed',D.c.seed,'scenario',"S04",'calls',numel(rec),'claims',height(C),...
    'gptSessions',0,'gpt',"NOT_CONFIGURED",'actualApprovals',0,'status',"PARTIAL",'compute_s',toc(tic0));
decisionLog(fullfile(out,'run.json'),m);
if makeFigures,drawDecision(out);end
decisionSeal(root,out);verify_decision(out);
end
