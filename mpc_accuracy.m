function E=mpc_accuracy(out)
%MPC_ACCURACY Compare the ten-minute endpoint with persistence at the origin.
a=load(fullfile(out,'main.mat'),'L','c','o');L=a.L;root=fileparts(mfilename('fullpath'));
r=load(fullfile(root,'reports','phase6',a.c.parent,'road.mat'),'R');R=r.R;
T=readtable(fullfile(out,'trace.csv'));use=isfinite(T.error_person_min);
j=T.frame(use);E=table;
for v=["rain","depth","closed","area"]
    switch v
        case "rain",pred=T.forecast_mmph;truth=T.rain_mmph;naive=L.rain(j);
        case "depth",pred=T.forecast_m;truth=T.depth_m;naive=mean(R.depth_m(j,:),2);
        case "closed",pred=T.forecast_closed;truth=T.closed;naive=sum(R.stateCode(j,:)==4,2);
        case "area",pred=T.forecast_person_min;truth=T.actual_person_min;naive=sum(L.mpc.mass(:,j),1)'*a.o.ctrl.horizon_min;
    end
    err=pred(use)-truth(use);ref=naive(:)-truth(use);
    E=[E;table(v,numel(j),mean(err),mean(abs(err)),sqrt(mean(err.^2)),mean(abs(ref)),max(abs(err)),...
        'VariableNames',{'metric','samples','bias','MAE','RMSE','persistenceMAE','maxAE'})]; %#ok<AGROW>
end
writetable(E,fullfile(out,'accuracy.csv'));
end
