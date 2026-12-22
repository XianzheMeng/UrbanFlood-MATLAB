function out=run_people(makeFigures)
%RUN_PEOPLE Phase 7. No desktop or external services. Independent output per run.
if nargin==0, makeFigures=true; end
timer=tic; root=fileparts(mfilename('fullpath')); old=path; reset=onCleanup(@()path(old));
addpath(fullfile(root,'src','people'),fullfile(root,'src','hydrology'),fullfile(root,'src','visualization'));
id=['A07_' char(datetime('now','Format','yyyyMMdd_HHmmss_SSS'))]; out=fullfile(root,'reports','phase7',id);
[ok,msg,flag]=mkdir(out); assert(ok&&isempty(flag),'Agent:Folder','%s',msg);
copyfile(fullfile(root,'config','people.json'),out); copyfile(fullfile(root,'data','people','walk.csv'),out);
suite=testsuite(fullfile(root,'tests','unit','testPeople.m'));
for name=["Road","Drain","Wave","Surface","Rain","City"]
    suite=[suite testsuite(fullfile(root,'tests','unit',"test"+name+".m"))]; %#ok<AGROW>
end
r=run(suite);
tests=table(string({r.Name})',[r.Passed]',[r.Failed]',[r.Incomplete]',[r.Duration]',...
    'VariableNames',{'test','passed','failed','incomplete','duration_s'});
writetable(tests,fullfile(out,'tests.csv')); assertSuccess(r);
[R,c,T]=peopleInputs(root); writetable(T,fullfile(out,'benchmark.csv'));
P=spawnPeople(R,c); L=agentPolicy(R,c);
summary=table; sensitivityAudit=table;
for dt=[c.step_s;c.otherSteps_s(:)]'
    opt=c; opt.step_s=dt;
    for dyn=[true false]
        Z=simPeople(R,P,opt,L,dyn); s=agentStats(Z,opt); disp(s);
        summary=[summary;s]; %#ok<AGROW>
        if dt==c.step_s
            if dyn, dynamic=Z; tag="dynamic"; else, fixed=Z; tag="fixed"; end
            writetable(Z.events,fullfile(out,tag+"_events.csv"));
            writetable(Z.entries,fullfile(out,tag+"_entries.csv"));
            pop=removevars(Z.P,'route'); writetable(pop,fullfile(out,tag+"_people.csv"));
            counts=array2table([Z.time_s Z.counts Z.totalRisk Z.occupancy],...
                'VariableNames',["time_s" string(c.states)' "risk_min" compose("shelter%d",1:width(Z.occupancy))]);
            writetable(counts,fullfile(out,tag+"_counts.csv"));
        else
            sensitivityAudit=[sensitivityAudit;agentAudit(Z,R,opt)]; %#ok<AGROW>
        end
    end
end
writetable(sensitivityAudit,fullfile(out,'step_audit.csv'));
writetable(summary,fullfile(out,'summary.csv')); writetable(dynamic.changes,fullfile(out,'replans.csv'));
x=dynamic.P; y=fixed.P; done=isfinite(x.arrivalTime_s); other=isfinite(y.arrivalTime_s);
paired=table(x.id,x.buildingID,x.destinationShelter,done,other,x.arrivalTime_s,y.arrivalTime_s,...
    x.accumulatedRisk-y.accumulatedRisk,cellfun(@(u)numel(unique(u))<numel(u),x.route),...
    'VariableNames',{'id','buildingID','shelter','dynamic','fixed','dynamic_s','fixed_s','riskDelta','revisitedNode'});
writetable(paired,fullfile(out,'paired.csv'));
save(fullfile(out,'people.mat'),'dynamic','fixed','L','summary','c','paired','-v7');
meta=struct('run',id,'version',version,'release',c.version,'seed',c.seed,'parent',c.parent,...
    'path',['reports/phase7/' id],'tests',sum(tests.passed),'timestamp',char(datetime('now','Format','yyyy-MM-dd HH:mm:ss')),...
    'configHash',shaRain(fullfile(out,'people.json')),'parentHash',c.parentHash,...
    'peopleHash',shaRain(fullfile(out,'people.mat')),'benchHash',shaRain(fullfile(out,'walk.csv')),...
    'compute_s',toc(timer));
writelines(string(jsonencode(meta,'PrettyPrint',true)),fullfile(out,'run.json'));
A=verify_people(out); writetable(A,fullfile(out,'audit.csv'));
if makeFigures, drawPeople(out,out); end
fprintf('PASS %d/%d, %.1f seconds, %s\n',sum(tests.passed),height(tests),toc(timer),out);
end
