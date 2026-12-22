function out=run_drain(makeFigures)
%RUN_DRAIN Phase 5. Surface-to-sewer coupling, pump, storage and overflow.
if nargin==0, makeFigures=true; end
timer=tic; root=fileparts(mfilename('fullpath')); old=path; cleanup=onCleanup(@()path(old));
addpath(fullfile(root,'src','hydrology'),fullfile(root,'src','drainage'),fullfile(root,'src','visualization'));
id=['D05_' char(datetime('now','Format','yyyyMMdd_HHmmss_SSS'))];
out=fullfile(root,'reports','phase5',id);[ok,msg,flag]=mkdir(out);assert(ok&&isempty(flag),'Drain:Folder','%s',msg);
d=jsondecode(fileread(fullfile(root,'config','drain.json')));w=jsondecode(fileread(fullfile(root,'config','wave.json')));
[city,f,c,d,base]=drainInputs(root);g=drainGraph(city,d,c);t=city.terrain;
copyfile(fullfile(root,'config','drain.json'),out);copyfile(fullfile(root,'data','drain','rubinato_S1.csv'),out);
suite=[testsuite(fullfile(root,'tests','unit','testDrain.m')),testsuite(fullfile(root,'tests','unit','testWave.m')),...
    testsuite(fullfile(root,'tests','unit','testSurface.m')),testsuite(fullfile(root,'tests','unit','testRain.m')),testsuite(fullfile(root,'tests','unit','testCity.m'))];
r=run(suite);tests=table(string({r.Name})',[r.Passed]',[r.Failed]',[r.Incomplete]',[r.Duration]',...
    'VariableNames',{'test','passed','failed','incomplete','duration_s'});writetable(tests,fullfile(out,'tests.csv'));assertSuccess(r);
[T,coef]=drainBench(fullfile(out,'rubinato_S1.csv'),d);writetable(T,fullfile(out,'bench.csv'));
labels=["base","pumpLow","inletFail","poolSmall"]; S=table;
for k=1:numel(labels)
    dd=d;gg=g; label=labels(k);
    if label=="pumpLow",dd.reducedPump=.25;gg.pump=g.pump*dd.reducedPump;
    elseif label=="inletFail",gg.active(d.disabled)=false;
    elseif label=="poolSmall",gg.cap(26)=g.cap(26)*dd.smallPool;gg.on=dd.onFraction*gg.cap(26);gg.off=dd.offFraction*gg.cap(26);gg.area(26)=gg.cap(26)/g.depth(26);
    end
    ticCase=tic; z=coupledRun(t,f,c,dd,gg);elapsed=toc(ticCase);L=z.ledger;
    assert(max(abs(L.totalResidual_m3))<=c.absTol_m3 && min(L.minSurface_m)>=0 && ...
        all(L.maxNodeV_m3<=gg.cap(26)+1e-8) && all(L.capture_m3ps>=0 & L.return_m3ps>=0));
    save(fullfile(out,label+".mat"),'z','-v7');writetable(L,fullfile(out,label+"_ledger.csv"));
    [pk,ip]=max(L.storage_m3); [pv,iv]=max(L.pump_m3);[ov,io]=max(cumsum(L.overflow_m3));
captured=sum(L.dt_s.*L.capture_m3ps); returned=sum(L.dt_s.*L.return_m3ps); pumped=sum(L.pump_m3); overflow=sum(L.overflow_m3);
    row=table(label,elapsed,height(L)-1,sum(L.rejected),max(L.maxC),max(L.capture_m3ps),...
        captured,returned,pumped,overflow,L.storage_m3(end),pk,L.time_s(ip),pv,L.time_s(iv),...
        L.time_s(end),max(L.totalResidual_m3),max(abs(L.totalResidual_m3)),...
        'VariableNames',{'caseID','runtime_s','steps','retries','maxC','maxCapture_m3ps',...
        'captureTotal_m3','returnTotal_m3','pumpTotal_m3','overflowTotal_m3','endStorage_m3','peakStorage_m3',...
        'peakStorage_s','peakPump_m3ps','peakPump_s','end_s','maxResidualSigned_m3','maxResidualAbs_m3'});
    S=[S;row];writetable(S,fullfile(out,'summary.csv'));
    fprintf('%s: storage %.3f, pump %.3f, overflow %.3f, %.1fs\n',label,L.storage_m3(end),L.pump_m3(end),sum(L.overflow_m3),elapsed);
end
save(fullfile(out,'drain.mat'),'S','T','coef','city','base','g','-v7');
meta=struct('run',id,'version',version,'release',d.version,'parent',d.parent,'seed',d.seed,...
    'path',['reports/phase5/' id],'timestamp',char(datetime('now','Format','yyyy-MM-dd HH:mm:ss')),...
    'configHash',shaRain(fullfile(root,'config','drain.json')),'parentHash',shaRain(fullfile(root,'reports','phase4',d.parent,'wave.mat')),...
    'dataHash',shaRain(fullfile(out,'drain.mat')),'benchHash',shaRain(fullfile(out,'bench.csv')),...
    'summaryHash',shaRain(fullfile(out,'summary.csv')),'tests',sum(tests.passed),'compute_s',toc(timer));
writelines(string(jsonencode(meta,'PrettyPrint',true)),fullfile(out,'run.json'));
if makeFigures, drawDrain(out,out);end
fprintf('PASS %d/%d | %.1fs | %s\n',sum(tests.passed),height(tests),toc(timer),out);
end
