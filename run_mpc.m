function out=run_mpc(makeFigures,pairDir)
%RUN_MPC S04 main experiment. Run from project root, no extra toolboxes.
if nargin<1,makeFigures=true;end
root=fileparts(mfilename('fullpath'));old=path;restore=onCleanup(@()path(old));timer=tic;
if nargin<2,pairDir=fullfile(root,'reports','phase9','B09_20261218_142937_824');end
for d=["evacuation","optimization","people","hydrology","visualization"],addpath(fullfile(root,'src',d));end
id=['M09_' char(datetime('now','Format','yyyyMMdd_HHmmss_SSS'))];out=fullfile(root,'reports','phase9',id);
[ok,~,flag]=mkdir(out);assert(ok&&isempty(flag));disp(out)
for f=["mpc","rain","people","road","route"],copyfile(fullfile(root,'config',f+".json"),out);end
suite=testsuite(fullfile(root,'tests','unit','testControl.m'));
for name=["Route","People","Road","Drain","Wave","Surface","Rain","City"]
    suite=[suite testsuite(fullfile(root,'tests','unit',"test"+name+".m"))]; %#ok<AGROW>
end
r=run(suite);
tests=table(string({r.Name})',[r.Passed]',[r.Failed]',[r.Incomplete]',[r.Duration]',...
    'VariableNames',{'test','passed','failed','incomplete','duration_s'});
writetable(tests,fullfile(out,'tests.csv')); assertSuccess(r);
[R,c,o,P,A]=routeInputs(root);o.ctrl=jsondecode(fileread(fullfile(out,'mpc.json')));
assert(c.seed==o.ctrl.mainSeed);a=o.ctrl;
[Z,L]=routeCase(R,P,c,o,"mpc","prior");
audit=agentAudit(Z,R,c);V=validateMPC(R,L,Z);
writetable(audit,fullfile(out,'audit.csv'));writetable(V,fullfile(out,'validation.csv'));
[T,H,paths]=mpcForecastAudit(R,c,o,Z,L);
writetable(T,fullfile(out,'trace.csv'));writetable(H,fullfile(out,'candidates.csv'));
writetable(paths,fullfile(out,'paths.csv'));
[G,genes]=sequenceGA(L.mpc.objective,a);
save(fullfile(out,'main.mat'),'Z','L','c','o','G','genes','-v7');
writetable(array2table([G.seeds(:),G.best(end,:)',repmat(G.optimum,a.gaRuns,1)],...
    'VariableNames',{'seed','lastBest','dpOptimum'}),fullfile(out,'ga.csv'));
U=[measureMPC(A.fixed,R,c,"fixed");measureMPC(A.dynamic,R,c,"risk");measureMPC(Z,R,c,"mpc")];
D=struct; D.mpc=mpcSample(Z,R);D.risk=mpcSample(A.dynamic,R);D.fixed=mpcSample(A.fixed,R);
clear A
% One-factor changes from the same initial people. Freeze uses the first MPC tree.
tags=["distance","greedy","window","freeze","noRisk","noQueue","riskLow","riskHigh",...
      "queueLow","queueHigh","short","long","capLow","capHigh","dt5","dt20"];
params=struct;
for tag=tags
    v=o;Q=R;cc=c;mode="mpc";method="prior";
    switch tag
        case "distance",mode=tag;
        case "greedy",mode="progressive";method="greedy";
        case "window",mode=tag;
        case "freeze",v.ctrl.freeze=true;
        case "noRisk",v.ctrl.riskMultiplier=0;
        case "noQueue",v.ctrl.queueMultiplier=0;
        case "riskLow",v.ctrl.weights(4)=a.weights(4)*.5;
        case "riskHigh",v.ctrl.weights(4)=a.weights(4)*1.5;
        case "queueLow",v.ctrl.weights(8)=a.weights(8)*.5;
        case "queueHigh",v.ctrl.weights(8)=a.weights(8)*1.5;
        case "short",v.ctrl.horizon_min=5;
        case "long",v.ctrl.horizon_min=15;
        case "capLow",Q.capacity_ppm=.8*R.capacity_ppm;
        case "capHigh",Q.capacity_ppm=1.2*R.capacity_ppm;
        case "dt5",cc.step_s=5;
        case "dt20",cc.step_s=20;
    end
    if v.ctrl.freeze
        B=rmfield(L,'opt'); z=simPeople(R,P,c,B,false);
    else
        [z,B]=routeCase(Q,P,cc,v,mode,method);
        if mode=="mpc",validateMPC(Q,B,z);end
    end
    params.(tag)=struct('mode',mode,'reservation',method,'config',v.ctrl,'step_s',cc.step_s,...
        'capacityRatio',Q.capacity_ppm(1,1)/R.capacity_ppm(1,1));
    U=[U;measureMPC(z,Q,cc,tag)];D.(tag)=mpcSample(z,Q); %#ok<AGROW>
    writetable(U,fullfile(out,'summary.csv'));fprintf('%s %d arrivals\n',tag,U.arrived(end));
    clear z B
end
U.sameInputs=~ismember(U.arm,["capLow","capHigh","dt5","dt20"]);
U.front=paretoMPC([U.person_min,U.risk_min],U.sameInputs);
writetable(U,fullfile(out,'summary.csv'));save(fullfile(out,'study.mat'),'D','params','U','-v7');
writelines(string(jsonencode(params,'PrettyPrint',true)),fullfile(out,'variants.json'));
[stats,Y]=verify_mpc_pairs(pairDir);writetable(stats,fullfile(out,'statistics.csv'));writetable(Y,fullfile(out,'paired.csv'));
[~,parent]=fileparts(pairDir);
meta=struct('run',id,'parent',parent,'scenario',a.scenario,'seed',c.seed,'version',version,'release',a.version,...
 'tests',sum(tests.passed),'seconds',toc(timer),'configHash',shaRain(fullfile(out,'mpc.json')),...
 'mainHash',shaRain(fullfile(out,'main.mat')),'studyHash',shaRain(fullfile(out,'study.mat')));
writelines(string(jsonencode(meta,'PrettyPrint',true)),fullfile(out,'run.json'));
mpc_accuracy(out);mpc_observed(out);mpc_challenge(out);mpc_stress(out);mpc_revision(out);verify_mpc(out);
if makeFigures,drawMPC(out,out);end
disp(V);disp(out)
end




