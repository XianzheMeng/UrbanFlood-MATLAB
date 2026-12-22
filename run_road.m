function out=run_road(makeFigures)
%RUN_ROAD Test, replay coupled S04, audit and export a new immutable run.
if nargin==0, makeFigures=true; end
timer=tic; root=fileparts(mfilename('fullpath')); old=path; cleanup=onCleanup(@()path(old));
addpath(fullfile(root,'src','roads'),fullfile(root,'src','hydrology'),fullfile(root,'src','visualization'));
for name=["stateStep","roadMetrics"]
    assert(strcmpi(which(name),fullfile(root,'src','roads',name+".m")),'Road:Shadow','Shadowed %s',name);
end
id=['R06_' char(datetime('now','Format','yyyyMMdd_HHmmss_SSS'))];
out=fullfile(root,'reports','phase6',id);
[ok,msg,flag]=mkdir(out); assert(ok&&isempty(flag),'Road:Folder','%s',msg);
copyfile(fullfile(root,'config','road.json'),out);
copyfile(fullfile(root,'data','road','video.csv'),out);
suite=testsuite(fullfile(root,'tests','unit','testRoad.m'));
for name=["Drain","Wave","Surface","Rain","City"]
    suite=[suite testsuite(fullfile(root,'tests','unit',"test"+name+".m"))]; %#ok<AGROW>
end
r=run(suite);
T=table(string({r.Name})',[r.Passed]',[r.Failed]',[r.Incomplete]',[r.Duration]',...
    'VariableNames',{'test','passed','failed','incomplete','duration_s'});
writetable(T,fullfile(out,'tests.csv')); assertSuccess(r);
[R,S]=roadRiskRun(root); c=R.cfg;
save(fullfile(out,'road.mat'),'R','-v7');
writetable(S,fullfile(out,'sensitivity.csv'));
V=readtable(fullfile(out,'video.csv'));
V.estimate_kmh=carLimit(V.depth_mm,c);
V.error_kmh=V.estimate_kmh-V.observed_kmh; writetable(V,fullfile(out,'bench.csv'));
meta=struct('run',id,'version',version,'release',c.version,'parent',c.parent,...
    'path',['reports/phase6/' id],'seed',c.seed,'tests',sum(T.passed),'compute_s',toc(timer),...
    'timestamp',char(datetime('now','Format','yyyy-MM-dd HH:mm:ss')),'parentHash',c.baseHash,...
    'configHash',shaRain(fullfile(out,'road.json')),'dataHash',shaRain(fullfile(out,'road.mat')),...
    'videoHash',shaRain(fullfile(out,'video.csv')));
writelines(string(jsonencode(meta,'PrettyPrint',true)),fullfile(out,'run.json'));
[A,M,E]=verify_road(out); writetable(A,fullfile(out,'audit.csv'));
writetable(M,fullfile(out,'map.csv')); writetable(E,fullfile(out,'events.csv'));
P=R.probe; i=R.probeIndex;
Q=table(R.time_s(1:end-1)/60,repmat(R.roads.edgeID(i),numel(R.time_s)-1,1),...
    P.arrivals(:,i),P.demand(:,i),P.slots(:,i),P.served(:,i),P.queue(:,i),P.ratio(:,i),...
    'VariableNames',{'start_min','edgeID','in','demand','slots','out','waitingEnd','ratio'});
writetable(Q,fullfile(out,'probe.csv'));
counts=zeros(numel(R.time_s),4); km=counts;
for j=1:4
    counts(:,j)=sum(R.stateCode==j,2); km(:,j)=double(R.stateCode==j)*R.roads.length_m/1000;
end
assert(all(sum(counts,2)==height(R.roads)) && max(abs(sum(km,2)-sum(R.roads.length_m)/1000))<1e-10);
Z=array2table([R.time_s/60 counts km],'VariableNames',["minute" R.stateNames'+"_n" R.stateNames'+"_km"]);
writetable(Z,fullfile(out,'timeline.csv'));
disp(Z([R.mapIndex end],:));disp(S);disp(V);
if makeFigures, drawRoad(out,out); end
fprintf('PASS %d/%d | %.1fs | %s\n',sum(T.passed),height(T),toc(timer),out);
end

