function out=run_rain()
%RUN_RAIN Offline Phase 2 reproducibility entry. All plots use MATLAB.
% Returns a fresh run directory containing test logs, inputs and derived data.
timer=tic; root=fileparts(mfilename('fullpath'));
old=path; restore=onCleanup(@()path(old));
addpath(fullfile(root,'src','hydrology'),fullfile(root,'src','visualization'));
id=['R02_' char(datetime('now','Format','yyyyMMdd_HHmmss_SSS'))];
out=fullfile(root,'reports','phase2',id);
[ok,msg,flag]=mkdir(out); assert(ok && isempty(flag),'Rain:Folder','Cannot start run: %s',msg);
file=fullfile(root,'config','rain.json'); copyfile(file,out);
c=jsondecode(fileread(file));
parent=fullfile(root,'reports','phase1',c.cityRun);
prior=jsondecode(fileread(fullfile(parent,'run.json')));
input=fullfile(parent,'city.mat');
assert(strcmp(shaRain(input),prior.dataHash),'Rain:Parent','Phase 1 input checksum changed.');
city=load(input,'s');
obs=fullfile(root,'data','rain_obs','utc72'); copyfile(fullfile(obs,'sources.csv'),out);
tests=fullfile(root,'tests','unit');
r=run([testsuite(fullfile(tests,'testRain.m')),testsuite(fullfile(tests,'testCity.m'))]);
summary=table(string({r.Name})',[r.Passed]',[r.Failed]',[r.Incomplete]',[r.Duration]',...
    'VariableNames',{'test','passed','failed','incomplete','duration_s'});
writetable(summary,fullfile(out,'tests.csv')); assertSuccess(r);
result=rainStudy(c,city.s.terrain);
[result.pairs,result.gauges,result.editor]=gaugeAudit(obs,c.compare);
result.config=c;
for name=["curves","stats","steps","snapshots","refinement","pairs","gauges","editor"]
    writetable(result.(name),fullfile(out,name+".csv"),'Encoding','UTF-8');
end
for i=1:height(result.snapshots)
    writematrix(result.maps(:,:,i),fullfile(out,sprintf('S04_%02dmin_mmph.csv',result.snapshots.min(i))));
end
writematrix(result.depth,fullfile(out,'S04_total_mm.csv'));
data=fullfile(out,'rain.mat'); save(data,'result','-v7');
meta=struct('run',id,'version',version,'release',c.version,'parent',c.cityRun,...
    'path',['reports/phase2/' id],'timestamp',char(datetime('now','TimeZone','local','Format',"yyyy-MM-dd'T'HH:mm:ssXXX")),...
    'configHash',shaRain(file),'cityHash',prior.dataHash,'dataHash',shaRain(data),...
    'passed',sum(summary.passed),'compute_s',toc(timer));
writelines(string(jsonencode(meta,'PrettyPrint',true)),fullfile(out,'run.json'));
drawRain(out,out);
meta.total_s=toc(timer);
writelines(string(jsonencode(meta,'PrettyPrint',true)),fullfile(out,'run.json'));
disp(result.stats); disp(result.gauges); disp(result.refinement);
fprintf('PASS %d/%d | %.2f s | %s\n',sum(summary.passed),numel(r),meta.total_s,out);
end
