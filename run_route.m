function out=run_route(makeFigures)
%RUN_ROUTE Phase 8. Run paired search, allocation and online routing experiments.
if nargin==0,makeFigures=true;end
root=fileparts(mfilename('fullpath'));old=path;reset=onCleanup(@()path(old));timer=tic;
addpath(fullfile(root,'src','evacuation'),fullfile(root,'src','people'),...
    fullfile(root,'src','hydrology'),fullfile(root,'src','visualization'));
id=['E08_' char(datetime('now','Format','yyyyMMdd_HHmmss_SSS'))];
out=fullfile(root,'reports','phase8',id);[ok,msg,flag]=mkdir(out);assert(ok&&isempty(flag),'Route:Folder','%s',msg);
copyfile(fullfile(root,'config','route.json'),out);
suite=testsuite(fullfile(root,'tests','unit','testRoute.m'));
for name=["People","Road","Drain","Wave","Surface","Rain","City"]
    suite=[suite testsuite(fullfile(root,'tests','unit',"test"+name+".m"))]; %#ok<AGROW>
end
r=run(suite);
tests=table(string({r.Name})',[r.Passed]',[r.Failed]',[r.Incomplete]',[r.Duration]',...
    'VariableNames',{'test','passed','failed','incomplete','duration_s'});
writetable(tests,fullfile(out,'tests.csv'));assertSuccess(r);
[R,c,o,P,A]=routeInputs(root);
[allocation,X]=routeAllocAudit(R,P,o);writetable(allocation,fullfile(out,'allocation.csv'));
modes=["fixed","risk","distance","queue","guard","window","progressive","progressive","progressive"];
methods=[repmat("prior",1,7),"greedy","flow"];
tags=["fixed","risk","distance","queue","guard","window","progressive","greedy","flow"];
T=table; audits=table; data=struct; samples=table;
for i=1:numel(tags)
    tag=tags(i);
    if i==1
        Z=A.fixed; s=agentStats(Z,c);s.policy="fixed";s.assignment="prior";
    else
        [Z,L,s]=routeCase(R,P,c,o,modes(i),methods(i));
        if i==2
            assert(isequaln(Z.history,A.dynamic.history),'Route:Baseline','Upstream replay diverged.');
            examples=routeExample(R,P,c,o,A.dynamic,L); writetable(examples,fullfile(out,'paths.csv'));
        end
        if tag=="progressive"
            save(fullfile(out,'route.mat'),'Z','L','X','c','o','-v7');
            E=routeEvents(R,Z,L);writetable(E,fullfile(out,'replans.csv'));
            writetable(Z.entries,fullfile(out,'entries.csv'));writetable(Z.events,fullfile(out,'states.csv'));
            S=R.city.shelters; S.occupied=Z.occupancy(end,:)';S.available=S.capacity-S.occupied;
            S.rejectedNearest=X.nominal.nearest'*ones(height(X.nominal.nearest),1)-S.capacity;
            S.rejectedNearest=max(S.rejectedNearest,0); writetable(S,fullfile(out,'shelters.csv'));
            Q=routeProof(R,L);writetable(Q,fullfile(out,'proof.csv'));
        end
    end
    y=agentAudit(Z,R,c); y.tag=tag; audits=[audits;y]; %#ok<AGROW>
    s.tag=tag;T=[T;s]; %#ok<AGROW>
    for a=[191 o.testCaseID]
        row=table(tag,a,Z.P.destinationShelter(a),Z.P.arrivalTime_s(a),...
            string(mat2str(Z.P.route{a})),Z.P.accumulatedRisk(a),...
            'VariableNames',{'arm','id','destination','arrival_s','route','risk_min'});
        samples=[samples;row]; %#ok<AGROW>
    end
    data.(tag)=struct('counts',Z.counts,'occupancy',Z.occupancy,'totalRisk',Z.totalRisk,...
        'arrival',Z.P.arrivalTime_s,'risk',Z.P.accumulatedRisk,'dest',Z.P.destinationShelter,...
        'queue',Z.queue,'admitted',Z.admitted);
    writetable(T,fullfile(out,'summary.csv'));writetable(audits,fullfile(out,'audit.csv'));
    fprintf('%s %d arrived | %.1f risk\n',tag,s.arrived,s.risk_min);
end
writetable(samples,fullfile(out,'cases.csv'));
save(fullfile(out,'compare.mat'),'data','T','examples','allocation','samples','-v7');
meta=struct('run',id,'release',o.version,'matlab',version,'seed',o.seed,'parent',o.parent,...
    'tests',sum(tests.passed),'configHash',shaRain(fullfile(out,'route.json')),...
    'routeHash',shaRain(fullfile(out,'route.mat')),'compareHash',shaRain(fullfile(out,'compare.mat')),...
    'timestamp',char(datetime('now','Format','yyyy-MM-dd HH:mm:ss')),'seconds',toc(timer));
writelines(string(jsonencode(meta,'PrettyPrint',true)),fullfile(out,'run.json'));
route_diagnostics(out);
route_event_trials(out);
verify_route(out);
if makeFigures,drawRoute(out,out);end
disp(out);
end

