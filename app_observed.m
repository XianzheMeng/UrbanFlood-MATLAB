function app_observed(out)
%APP_OBSERVED Use observed precipitation in a synthetic catchment, offline only.
root=fileparts(mfilename('fullpath'));addpath(genpath(fullfile(root,'src')));
B=liveSetup(root);cfg=B.rain.compare;
[pairs,~,editor]=gaugeAudit(fullfile(root,'data','rain_obs','utc72'),cfg);
assert(height(pairs)==144&&all(pairs.status=="PASS"));
% Fixed rule per station: maximum consecutive pair of full UTC hours; earliest tie.
T=table;
for id=cfg.stations(:)'
    H=pairs(pairs.WBAN==id,:);G=editor(editor.WBAN==id,:);
    [~,j]=max(H.hourly_mm(1:end-1)+H.hourly_mm(2:end));
    G=G(12*(j-1)+(1:24),:);G.start_min=G.start_min-60*(j-1);G.end_min=G.end_min-60*(j-1);
    spec=B.rain.scenarios(1);spec.profile=G{:,2:5};
    spec.total_mm=sum(G.observed_mm);spec.peak_mmph=max(G.left_mmph);
    % Reuse the uniform S01 slot in memory only. liveInit replaces L.rain before routeUpdate.
    spec.description='Uniform point-gauge replay';spec.kind='step';
    B.rain.scenarios(1)=spec;X=liveInit(B,spec.id,100,100,0);
    assert(isequal(X.L.rain,rainAt(rainProfile(G),X.R.time_s)));
    for k=1:120
        X=liveAdvance(X,B);
        if mod(k,5)==0
            u=k/5;[~,dep]=rainAt(X.f.p,X.time);
            assert(abs(dep-sum(G.observed_mm(1:u)))<1e-9);
        end
    end
    area=B.m.A*numel(X.h);h1=H.hourly_mm(j);h2=H.hourly_mm(j+1);
    assert(abs(X.total(1)-area*(h1+h2)/1000)<B.c.absTol_m3);
    T=[T;table(id,H.end_UTC(j),H.end_UTC(j+1),h1,h2,X.total(1),X.error,max(X.track(:,3)),X.counts(5),X.counts(8),...
        'VariableNames',{'WBAN','end1_UTC','end2_UTC','hour1_mm','hour2_mm','rainVolume_m3','residual_m3','peak_m','arrived','unresolved'})]; %#ok<AGROW>
    writetable(G,fullfile(out,"observed"+id+".csv"));writematrix(X.track,fullfile(out,"replay"+id+".csv"));
end
writetable(T,fullfile(out,'observed.csv'));writetable(pairs,fullfile(out,'hours.csv'));disp(T);
end

