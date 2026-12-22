function out=decision_micro(parent,frames)
%DECISION_MICRO Causal forecast challenger. No policy changes or approvals.
% Hold the current road fields and tree fixed during each ten-minute forecast.
% Reconstruct the prefix from initial covariates, without future agent states.
root=fileparts(mfilename('fullpath'));old=path;cleanup=onCleanup(@()path(old));
for d=["evacuation","people","hydrology","llm","optimization"],addpath(fullfile(root,'src',d));end
if nargin<2,frames=1:111;end
assert(isrow(frames)&&all(ismember(frames,1:111))&&numel(unique(frames))==numel(frames));
m=jsondecode(fileread(fullfile(parent,'run.json')));D=decisionInputs(root);assert(D.version==string(m.state));
id="X10_"+string(datetime('now','Format','yyyyMMdd_HHmmss_SSS'));
out=fullfile(root,'reports','phase10',id);[ok,~,flag]=mkdir(out);assert(ok&&isempty(flag));disp(out);
T=table;
for k=frames
    timer=tic;forecast=decisionMicroForecast(D,k);ms=toc(timer)*1000;
    M=D.L.mpc;group=M.arrivals(k,M.pick(k));
    % Read the held-out simulation only AFTER the forecast is finalized.
    j=1+(k-1)*6;realized=D.Z.counts(j+60,5)-D.Z.counts(j,5);
    T=[T;table(k,k-1,group,forecast,realized,forecast-realized,group-realized,ms,...
        'VariableNames',{'frame','minute','group','micro','simulation','microError','groupError','ms'})]; %#ok<AGROW>
    if mod(k,10)==0,fprintf('%d windows\n',k);end
end
writetable(T,fullfile(out,'windows.csv'));B=table;
for subset=["all","disjoint"]
    keep=true(height(T),1);if subset=="disjoint",keep=mod(T.minute,10)==0;end
    for col=["groupError","microError"]
        x=T.(col)(keep);if isempty(x),continue;end
        B=[B;table(subset,col,numel(x),mean(x),mean(abs(x)),sqrt(mean(x.^2)),max(abs(x)),...
            'VariableNames',{'subset','model','n','bias','MAE','RMSE','maxAbs'})]; %#ok<AGROW>
    end
end
writetable(B,fullfile(out,'summary.csv'));disp(B);
decisionLog(fullfile(out,'run.json'),struct('run',id,'parent',m.run,'status',"EXPLORATORY",...
    'engine',shaRain(fullfile(root,'src','llm','decisionMicroForecast.m')),'source',shaRain(fullfile(root,'decision_micro.m')),'windows',shaRain(fullfile(out,'windows.csv')),...
    'summary',shaRain(fullfile(out,'summary.csv')),'seed',D.c.seed,'configHash',m.configHash));
end



