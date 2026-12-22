function out=run_wave(makeFigures)
%RUN_WAVE Phase 4: non-destructive offline diffusion-wave study.
if nargin==0, makeFigures=true; end
timer=tic; root=fileparts(mfilename('fullpath'));
old=path; cleanup=onCleanup(@()path(old));
addpath(fullfile(root,'src','hydrology'),fullfile(root,'src','visualization'));
id=['W04_' char(datetime('now','Format','yyyyMMdd_HHmmss_SSS'))];
out=fullfile(root,'reports','phase4',id);
[ok,msg,flag]=mkdir(out); assert(ok && isempty(flag),'Wave:Folder','%s',msg);
file=@(name)fullfile(out,name);
copyfile(fullfile(root,'config','wave.json'),out);
copyfile(fullfile(root,'data','flume','kirstetter.csv'),out);
[t,f,c,previous,w]=waveInputs(root);
copyfile(fullfile(root,'reports','phase3',w.parent,'surface.json'),out);
fprintf('%s | MATLAB %s | parent %s\n',id,version,w.parent);
suite=testsuite(fullfile(root,'tests','unit','testWave.m'));
for name=["Surface","Rain","City"]
    suite=[suite testsuite(fullfile(root,'tests','unit',"test"+name+".m"))]; %#ok<AGROW>
end
r=run(suite);
tests=table(string({r.Name})',[r.Passed]',[r.Failed]',[r.Incomplete]',[r.Duration]',...
    'VariableNames',{'test','passed','failed','incomplete','duration_s'});
writetable(tests,file('tests.csv')); assertSuccess(r);
[F,flumes]=waveFlume(c,w,file('kirstetter.csv'));
writetable(F,file('flume.csv'));
base=c; base.flatDonor=true;
[G0,original]=waveDisk(base,w);
[G,disks]=waveDisk(c,w);
assert(all(G.relL1<G0.relL1) && all(diff(G.linf_m)<0),'Wave:Front','Front error failed.');
writetable(G0,file('disk_original.csv')); writetable(G,file('disk.csv'));
% Second radius and different end-time ratio, without retuning.
v=w; v.gridCounts=[32 64 128]; v.radius_m=.72; v.gridStart_s=480; v.gridEnd_s=720;
[check,extra]=waveDisk(c,v);
writetable(check,file('disk_check.csv'));
save(file('bench.mat'),'flumes','disks','original','extra','v','-v7');
S=table; labels=["T2","T4","T1","E4","E6","G5"];
for k=1:numel(labels)
    spec=c; terrain=t; storm=f; label=labels(k);
    if k<=3, spec.dt_s=w.steps_s(k);
    elseif k<=5, spec.slopeFloor=w.floorChecks(k-3);
    else, [terrain,storm]=waveRefine(t,f,c);
    end
    ticCase=tic; s=waveRun(terrain,storm,spec); elapsed=toc(ticCase);
    L=s.ledger;
    assert(abs(L.rain_m3(end)-30000)<c.absTol_m3 && all(L.CFL<=c.cflLimit));
    [peak,ip]=max(L.max_m); [avg,ia]=max(L.mean_m); [ar,ir]=max(L.area_m2);
    [iy,ix]=ind2sub(size(terrain.Z),L.peakCell(ip));
    row=table(label,terrain.dx,spec.dt_s,spec.slopeFloor,elapsed,height(L)-1,sum(L.rejected),...
        max(L.CFL),max(L.maxSpeed_mps),max(L.implicitFaces),max(L.solveError_m),...
        max(L.absError_m3),max(L.relative),L.rain_m3(end),L.inf_m3(end),L.out_m3(end),...
        L.storage_m3(end),peak,L.time_s(ip),terrain.xCenters(ix),terrain.yCenters(iy),...
        avg,L.time_s(ia),ar,L.time_s(ir),L.max_m(end),L.area_m2(end),...
        'VariableNames',{'id','dx_m','step_s','floor','runtime_s','steps','retries','maxC',...
        'maxFace_mps','implicitMax','solveError_m','maxBalance_m3','maxRelative','rain_m3',...
        'inf_m3','out_m3','end_m3','peak_m','peak_s','x_m','y_m','meanPeak_m','meanPeak_s',...
        'area_m2','area_s','finalPeak_m','finalArea_m2'});
    writetable(L,file(label+"_ledger.csv")); save(file(label+".mat"),'s','-v7');
    row.sha256=string(shaRain(file(label+".mat")));
    S=[S;row]; %#ok<AGROW>
    writetable(S,file('summary.csv'));
    fprintf('%s: %.5f m, %.3f m3 out, %d retries, %.1f s\n',label,peak,L.out_m3(end),sum(L.rejected),elapsed);
    if label=="T1", focus=s; end
    if label=="G5", fine=s; end
end
save(file('wave.mat'),'S','t','focus','fine','previous','G','G0','check','F','w','-v7');
meta=struct('run',id,'version',version,'release',w.version,'parent',w.parent,'seed',w.seed,...
    'path',['reports/phase4/' id],'timestamp',char(datetime('now','Format','yyyy-MM-dd HH:mm:ss')),...
    'configHash',shaRain(file('wave.json')),'surfaceHash',shaRain(file('surface.json')),...
    'dataHash',shaRain(file('wave.mat')),'benchHash',shaRain(file('bench.mat')),...
    'summaryHash',shaRain(file('summary.csv')),'tests',sum(tests.passed),'compute_s',toc(timer));
writelines(string(jsonencode(meta,'PrettyPrint',true)),file('run.json'));
if makeFigures, drawWave(out,out); end
fprintf('Completed %d/%d | %.1f s | %s\n',sum(tests.passed),height(tests),toc(timer),out);
end
