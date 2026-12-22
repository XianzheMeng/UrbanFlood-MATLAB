function [F,cases]=waveFlume(c,w,file)
%WAVEFLUME Run the actual 2D update on a single-column sloping strip.
obs=readtable(file); a=c.flume; c.boundary='free';
c.dt_s=w.flumeDt_s; c.end_s=a.duration_s; c.vector_min=-1; c.frame_s=10;
F=table; cases=cell(height(obs),numel(w.flumeCells));
for j=1:numel(w.flumeCells)
    n=w.flumeCells(j);
    for k=1:height(obs)
        S=obs.slope(k); c.outletSlope=S;
        dy=a.length_m/sqrt(1+S^2)/n; I=obs.target_mmph(k);
        [t,f]=waveBox(((1:n)'-.5)*dy*S,a.width_m,dy,I,a.roughness);
        s=waveRun(t,f,c); L=s.ledger; cases{k,j}=s;
        plateau=I/3.6e6*n*dy*a.width_m*a.water_kgm3*1000;
        flow=L.out_m3ps*a.water_kgm3*1000;
        p=find(flow>=.1*plateau,1);
        onset=interp1(flow(p-1:p),L.time_s(p-1:p),.1*plateau);
        F=[F;table(k,n,I,S,obs.obs_t10_s(k),onset,onset-obs.obs_t10_s(k),obs.obs_gps(k),...
            flow(end),flow(end)/obs.obs_gps(k)-1,max(L.CFL),max(L.absError_m3),...
            'VariableNames',{'caseID','n','rain_mmph','slope','obs_s','model_s','error_s',...
            'obs_gps','model_gps','flowBias','maxC','maxBalance_m3'})]; %#ok<AGROW>
    end
end
end
