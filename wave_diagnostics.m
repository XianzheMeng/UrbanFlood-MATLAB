function [peakCheck,spatialCheck]=wave_diagnostics(src)
%WAVE_DIAGNOSTICS Check local-peak observability and spatial disagreements.
D=load(fullfile(src,'wave.mat'));
B=load(fullfile(src,'bench.mat'),'flumes');
obs=readtable(fullfile(src,'kirstetter.csv'));
peakCheck=D.F;
peakCheck.observedMax_s=obs.obs_firstMax_s(peakCheck.caseID);
peakCheck.firstMax_s=nan(height(peakCheck),1);
peakCheck.maxDrop_gps=zeros(height(peakCheck),1);
for k=1:numel(B.flumes)
    s=B.flumes{k}; L=s.ledger;
    q=L.out_m3ps*s.cfg.flume.water_kgm3*1000;
    % Require a rise, then a fall distinguishable from floating-point noise.
    p=find(diff(q(1:end-1))>1e-10 & diff(q(2:end))< -1e-10,1);
    if ~isempty(p), peakCheck.firstMax_s(k)=L.time_s(p+1); end
    peakCheck.maxDrop_gps(k)=max([0;-diff(q)]);
end
coarse=D.focus; fine=D.fine;
H=fine.frames; wet=coarse.cfg.threshold_m;
A=(H(1:2:end,1:2:end,:)+H(2:2:end,1:2:end,:)+H(1:2:end,2:2:end,:)+H(2:2:end,2:2:end,:))/4;
delta=reshape(A-coarse.frames,[],numel(coarse.frameTimes));
delta=delta(~D.t.buildingMask(:),:);
cross=xor(A>wet,coarse.frames>wet);
spatialCheck=table(coarse.frameTimes',mean(abs(delta))',min(delta)',max(delta)',...
    sum(abs(delta)>.01)',reshape(sum(cross,[1 2]),[],1),...
    'VariableNames',{'time_s','mae_m','min_m','max_m','over1cmCells','thresholdDisagreements'});
end
