function out=run_people_pairs(src)
%RUN_PEOPLE_PAIRS 30 new paired populations, fixed hydraulic scenario and policies.
root=fileparts(mfilename('fullpath')); old=path; reset=onCleanup(@()path(old));
addpath(fullfile(root,'src','people'),fullfile(root,'src','hydrology'));
[R,c,~]=peopleInputs(root);
meta=jsondecode(fileread(fullfile(src,'run.json')));
assert(strcmp(meta.configHash,shaRain(fullfile(root,'config','people.json'))) && ...
    strcmp(meta.peopleHash,shaRain(fullfile(src,'people.mat'))));
L=agentPolicy(R,c);
id=['M07_' char(datetime('now','Format','yyyyMMdd_HHmmss_SSS'))];
out=fullfile(root,'reports','phase7',id); [ok,msg,flag]=mkdir(out);
assert(ok&&isempty(flag),'Agent:Folder','%s',msg);
n=30; seeds=c.seed+(1:n); results=table; failures=table;
writelines(string(jsonencode(struct('parent',meta.run,'configHash',meta.configHash,...
    'seeds',seeds,'release',version,'scenario','S04','step_s',c.step_s),...
    'PrettyPrint',true)),fullfile(out,'plan.json'));
for seed=seeds
    try
        c.seed=seed; P=spawnPeople(R,c); pair=table; raw=struct;
        for dyn=[true false]
            Z=simPeople(R,P,c,L,dyn); s=agentStats(Z,c);
            assert(all(sum(Z.counts,2)==height(P)) && all(Z.occupancy<=R.city.shelters.capacity','all'));
            s.seed=seed; pair=[pair;s]; %#ok<AGROW>
            if dyn, tag='dynamic'; else, tag='fixed'; end
            raw.(tag)=struct('counts',Z.counts,'arrival_s',Z.P.arrivalTime_s,...
                'risk',Z.P.accumulatedRisk,'occupancy',Z.occupancy,'time_s',Z.time_s);
            clear Z
        end
        save(fullfile(out,"seed_"+seed+".mat"),'raw','seed','-v7');
        results=[results;pair]; %#ok<AGROW>
        writetable(results,fullfile(out,'observations.csv'));
        fprintf('seed=%d  arrivals=%d / %d\n',seed,pair.arrived);
    catch err
        reason=string(getReport(err,'basic','hyperlinks','off'));
        failures=[failures;table(seed,reason)]; %#ok<AGROW>
        writetable(failures,fullfile(out,'failures.csv'));
    end
end
assert(height(results)==2*n,'Agent:Pairs','Incomplete pairs. Inspect failures.csv.');
T=verify_people_pairs(out); writetable(T,fullfile(out,'statistics.csv'));
disp(T(T.group=="delta",:));disp(out);
end
