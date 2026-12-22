function out=run_route_pairs()
%RUN_ROUTE_PAIRS Paired Phase 8 experiments. Reuse audited controls by seed.
root=fileparts(mfilename('fullpath'));old=path;reset=onCleanup(@()path(old));
addpath(fullfile(root,'src','evacuation'),fullfile(root,'src','people'),fullfile(root,'src','hydrology'));
[R,c,o]=routeInputs(root);
id=['B08_' char(datetime('now','Format','yyyyMMdd_HHmmss_SSS'))];
out=fullfile(root,'reports','phase8',id);[ok,msg,flag]=mkdir(out);assert(ok&&isempty(flag),'Route:Folder','%s',msg);
src=fullfile(root,'reports','phase7',o.pairs);
verify_people_pairs(src);
seeds=o.pairSeeds(1):o.pairSeeds(2);
assert(numel(seeds)==30); copyfile(fullfile(root,'config','route.json'),out);
plan=struct('run',id,'release',version,'parent',o.pairs,'seeds',seeds,...
    'configHash',shaRain(fullfile(out,'route.json')),'controlHash',shaRain(fullfile(src,'observations.csv')),...
    'arms',["window","progressive","flow"],'scenario','S04');
writelines(string(jsonencode(plan,'PrettyPrint',true)),fullfile(out,'plan.json'));
failed=table; t0=tic;
for seed=seeds
    try
        c.seed=seed; P=spawnPeople(R,c); raw=struct;
        for arm=plan.arms
            method="prior"; mode=arm;
            if arm=="flow",mode="progressive";method="flow";end
            Z=routeCase(R,P,c,o,mode,method);
            raw.(arm)=struct('id',P.id,'dest',Z.P.destinationShelter,'time_s',Z.time_s,...
                'arrival_s',Z.P.arrivalTime_s,'risk',Z.P.accumulatedRisk,'counts',Z.counts,...
                'occupancy',Z.occupancy,'changes',height(Z.changes));
        end
        save(fullfile(out,"seed_"+seed+".mat"),'raw','seed','-v7');
        fprintf('Seed %d, elapsed %.1f s\n',seed,toc(t0));
    catch err
        reason=string(getReport(err,'basic','hyperlinks','off'));
        failed=[failed;table(seed,reason)]; %#ok<AGROW>
        writetable(failed,fullfile(out,'failures.csv'));
    end
end
assert(isempty(failed),'Route:Pairs','Inspect failures.csv.');
[T,Y]=verify_route_pairs(out);
writetable(T,fullfile(out,'statistics.csv'));writetable(Y,fullfile(out,'observations.csv'));
disp(T(T.metric=="arrived",:));disp(out);
end
