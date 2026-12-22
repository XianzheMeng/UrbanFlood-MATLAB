function S=mpc_observed(out)
%MPC_OBSERVED External test of the rainfall component only, matched 5-min means.
root=fileparts(mfilename('fullpath'));old=path;restore=onCleanup(@()path(old));
for d=["evacuation","people","hydrology"],addpath(fullfile(root,'src',d));end
[R,c]=peopleInputs(root);cfg=jsondecode(fileread(fullfile(out,'rain.json')));
ctrl=jsondecode(fileread(fullfile(out,'mpc.json')));
[~,~,A]=gaugeAudit(fullfile(root,'data','rain_obs','utc72'),cfg.compare);
S=table;D=table;holdout=table;
for station=cfg.compare.stations(:)'
    b=A(A.WBAN==station,:);r=b.left_mmph;idx=(2:numel(r)-2)';
    valid=isfinite(r(idx-1)+r(idx)+r(idx+2));ix=idx(valid);
    % The same forecast function receives only the last two completed
    % intervals. Linear interpolation between those endpoints uses no future.
    data=table(repmat(station,size(ix)),b.end_min(ix),r(ix-1),r(ix),r(ix+2),...
        'VariableNames',{'station','issue_min','previous','hold','observed'});
    for model=["linear","damped"]
        a=ctrl;if model=="damped",a.damping_min=a.trend_min;end
        y=zeros(numel(ix),1);
        for j=1:numel(ix)
            rain=linspace(data.previous(j),data.hold(j),6);
            F=predictMPC(R,c,a,6,rain);y(j)=F.rain(end);
        end
        data.(model)=y;
    end
    for model=["hold","linear","damped"]
        e=data.(model)-data.observed;
        S=[S;table(station,model,numel(e),nnz(~valid),mean(abs(e)),sqrt(mean(e.^2)),mean(e),...
            'VariableNames',{'station','model','n','missing','MAE_mmph','RMSE_mmph','bias_mmph'})]; %#ok<AGROW>
    end
    % Exploratory refit following the full-window diagnostic. The last day
    % is excluded from parameter estimation, but aggregate errors were seen.
    train=data.issue_min+10<=48*60;test=data.issue_min>=48*60;
    X=[ones(height(data),1),data.hold,data.previous];
    coef=X(train,:)\data.observed(train);data.ar=max(0,X*coef);
    data.train=train;data.test=test;
    for model=["hold","linear","damped","ar"]
        e=data.(model)(test)-data.observed(test);
        holdout=[holdout;table(station,model,nnz(train),nnz(test),coef(1),coef(2),coef(3),...
            mean(abs(e)),sqrt(mean(e.^2)),mean(e),'VariableNames',{'station','model','training','testing',...
            'arIntercept','arLast','arPrev','MAE_mmph','RMSE_mmph','bias_mmph'})]; %#ok<AGROW>
    end
    D=[D;data]; %#ok<AGROW>
end
writetable(holdout,fullfile(out,'gauge_holdout.csv'));
writetable(S,fullfile(out,'gauge_metrics.csv'));writetable(D,fullfile(out,'gauge_windows.csv'));
end

