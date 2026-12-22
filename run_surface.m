function out=run_surface(makeFigures)
%RUN_SURFACE Offline Phase 3. run_surface(false) only builds data and tests.
% Every invocation creates a new versioned output. Uses no desktop or API.
if nargin==0, makeFigures=true; end
timer=tic; root=fileparts(mfilename('fullpath')); old=path;
restore=onCleanup(@()path(old));
addpath(fullfile(root,'src','hydrology'),fullfile(root,'src','visualization'));
id=['H03_' char(datetime('now','Format','yyyyMMdd_HHmmss_SSS'))];
out=fullfile(root,'reports','phase3',id);
[ok,msg,flag]=mkdir(out); assert(ok && isempty(flag),'Runoff:Folder','New folder required: %s',msg);
file=fullfile(root,'config','surface.json'); copyfile(file,out);
c=jsondecode(fileread(file));
parent=fullfile(root,'reports','phase2',c.rainRun);
prev=jsondecode(fileread(fullfile(parent,'run.json')));
rainfile=fullfile(parent,'rain.mat');
cityfile=fullfile(root,'reports','phase1',prev.parent,'city.mat');
assert(strcmp(shaRain(rainfile),prev.dataHash) && strcmp(shaRain(cityfile),prev.cityHash),...
    'Runoff:Source','Upstream checksum mismatch.');
a=load(cityfile,'s'); city=a.s; t=city.terrain;
b=load(rainfile,'result'); rain=b.result;
testdir=fullfile(root,'tests','unit');
suite=[testsuite(fullfile(testdir,'testSurface.m')),testsuite(fullfile(testdir,'testRain.m')),...
    testsuite(fullfile(testdir,'testCity.m'))];
r=run(suite);
tests=table(string({r.Name})',[r.Passed]',[r.Failed]',[r.Incomplete]',[r.Duration]',...
    'VariableNames',{'test','passed','failed','incomplete','duration_s'});
writetable(tests,fullfile(out,'tests.csv')); assertSuccess(r);
source=fullfile(root,'data','flume','kirstetter.csv'); copyfile(source,out);
[flume,rise]=flumeCheck(c,source);
writetable(flume,fullfile(out,'flume.csv')); writetable(rise,fullfile(out,'rise.csv'));
% Predefined matched scenarios and one-at-a-time structural checks.
cases=[string(c.focus);setdiff(string(c.scenarioIDs(:)),string(c.focus),'stable');...
    "coarse";"fine";"gateLow";"gateHigh";"closed";"Manning";"downhill"];
stats=table;
for i=1:numel(cases)
    spec=c; label=cases(i); name=string(c.focus);
    if ismember(label,string(c.scenarioIDs)), name=label; end
    switch label
        case "coarse", spec.dt_s=max(c.sensitivity_s);
        case "fine", spec.dt_s=min(c.sensitivity_s);
        case "gateLow", spec.gate_mps=c.gate_mps/2;
        case "gateHigh", spec.gate_mps=c.gate_mps*2;
        case "closed", spec.boundary='closed';
        case "Manning", spec.closure='manning';
        case "downhill", spec.routing='downhill';
    end
    scenario=rain.fields{find(rain.stats.id==name,1)};
    s=surfaceRun(t,scenario,spec); L=s.ledger;
    assert(abs(L.rain_m3(end)-scenario.p.total_mm*numel(t.Z)*t.dx*t.dy/1000)<c.absTol_m3,...
        'Runoff:Input','Total rain incorrect.');
    if i==1, focus=s; end
    [z,idx]=max(L.max_m); [my,im]=max(L.mean_m); [am,ia]=max(L.area_m2);
    [y,x]=ind2sub(size(t.Z),L.peakCell(idx));
    [reverseHead,count]=omittedHead(t,s.frames(:,:,end),spec);
    row=table(label,name,spec.dt_s,spec.gate_mps,string(spec.boundary),string(spec.closure),...
        L.rain_m3(end),L.roof_m3(end),L.inf_m3(end),L.out_m3(end),L.storage_m3(end),...
        my, L.time_s(im),z,L.time_s(idx),t.xCenters(x),t.yCenters(y),am,L.time_s(ia),...
        L.area_m2(end),max(L.absError_m3),max(L.relative),max(L.CFL),sum(L.rejected),...
        max(L.maxSpeed_mps),reverseHead,count,max(abs(s.peak-focus.peak),[],'all'),...
        'VariableNames',{'caseID','rainID','dt_s','gate_mps','boundary','closure','rain_m3','roof_m3',...
        'inf_m3','out_m3','end_m3','peakMean_m','peakMean_s','peak_m','peak_s','x_m','y_m','maxArea_m2',...
        'maxArea_s','endArea_m2','maxAbs_m3','maxRelative','maxC','retries','speed_mps','reverseHead_m',...
        'reverseEdges','maxPeakDiffFromS04_m'});
    row.routing=string(spec.routing);
    stats=[stats;row]; %#ok<AGROW>
    writetable(stats,fullfile(out,'summary.csv'));
    writetable(L,fullfile(out,label+"_ledger.csv"));
    save(fullfile(out,label+".mat"),'s','-v7');
    fprintf('%s: peak %.5g m, stored %.5g m3, reverse head %.5g m, elapsed %.2f s\n',...
        label,z,L.storage_m3(end),reverseHead,toc(timer));
end
for name=["peak","peakTime_s","duration_s","u","v"]
    writematrix(focus.(name),fullfile(out,"S04_"+name+".csv"));
end
meta=struct('run',id,'version',version,'release',c.version,'parent',c.rainRun,...
    'path',['reports/phase3/' id],'timestamp',char(datetime('now','TimeZone','local','Format',"yyyy-MM-dd'T'HH:mm:ssXXX")),...
    'configHash',shaRain(file),'cityHash',prev.cityHash,'rainHash',prev.dataHash,'flumeHash',shaRain(source),...
    'passed',sum(tests.passed),'compute_s',toc(timer));
save(fullfile(out,'surface.mat'),'focus','stats','city','flume','rise','-v7');
meta.dataHash=shaRain(fullfile(out,'surface.mat'));
writelines(string(jsonencode(meta,'PrettyPrint',true)),fullfile(out,'run.json'));
if makeFigures, drawSurface(out,out); end
meta.total_s=toc(timer);
writelines(string(jsonencode(meta,'PrettyPrint',true)),fullfile(out,'run.json'));
fprintf('PASS %d/%d | %.2f s | %s\n',sum(tests.passed),numel(r),meta.total_s,out);
end

function [d,n]=omittedHead(t,h,c)
% Diagnose residual reverse gradients, even when reverse flow is enabled.
m=runoffMesh(t,c);
missing=h(m.v)-h(m.u)-m.drop;
d=max([0;missing]); n=nnz(missing>c.wet_m);
end
