function out=run_mpc_pairs(out)
%RUN_MPC_PAIRS Paired S04 study. Prior controls are verified against stored inputs.
root=fileparts(mfilename('fullpath'));old=path;restore=onCleanup(@()path(old));
for folder=["optimization","evacuation","people","hydrology"],addpath(fullfile(root,'src',folder));end
[R,c,o]=routeInputs(root);o.ctrl=jsondecode(fileread(fullfile(root,'config','mpc.json')));
seeds=o.ctrl.firstSeed:o.ctrl.lastSeed; assert(numel(seeds)==30);
parent=fullfile(root,'reports','phase7',o.pairs);verify_people_pairs(parent);
arms=["distance","greedy","mpc"];
if nargin==0
    id=['B09_' char(datetime('now','Format','yyyyMMdd_HHmmss_SSS'))];
    out=fullfile(root,'reports','phase9',id);[ok,~,flag]=mkdir(out);assert(ok&&isempty(flag));
    plan=struct('id',id,'seeds',seeds,'scenario',o.ctrl.scenario,'parent',o.pairs,'config',o,'matlab',version);
    save(fullfile(out,'plan.mat'),'plan');writelines(string(jsonencode(plan,'PrettyPrint',true)),fullfile(out,'plan.json'));
else
    a=load(fullfile(out,'plan.mat'));assert(isequal(a.plan.config,o));
end
disp(out);timer=tic;
for seed=seeds
    file=fullfile(out,"seed_"+seed+".mat");if isfile(file),continue;end
    try
        c.seed=seed;P=spawnPeople(R,c);raw=struct;before=load(fullfile(parent,"seed_"+seed+".mat"));
        assert(seed==before.seed);
        raw.fixed=before.raw.fixed;raw.risk=before.raw.dynamic;
        for arm=arms
            if arm=="greedy"
                [Z,L]=routeCase(R,P,c,o,"progressive","greedy");
            else
                [Z,L]=routeCase(R,P,c,o,arm,"prior");
            end
            raw.(arm)=mpcSample(Z,R);
            if arm=="mpc",audit=validateMPC(R,L,Z);trace=L.mpc;end
            clear Z L
        end
        save(file,'raw','seed','audit','trace','P','-v7');
        fprintf('seed %d %.1fs\n',seed,toc(timer));
    catch err
        writelines(string(getReport(err,'extended','hyperlinks','off')),fullfile(out,"failure_"+seed+".txt"));
        rethrow(err)
    end
end
end
