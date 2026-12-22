function app_validation(out)
%APP_VALIDATION Predefined reference and one-factor perturbations, all 120 min.
root=fileparts(mfilename('fullpath'));addpath(root,genpath(fullfile(root,'src')));
c=SimulationController(root,true,fullfile(out,'engine'));guard=onCleanup(@()c.close());
D=decisionInputs(root,29);
ids=["S04","S01","S02","S03","S05","S04","S04","S04"];
settings=[repmat([100 100 0],5,1);0 100 0;100 50 0;100 100 13];
rows=zeros(numel(ids),12);delta=zeros(121,7);
for n=1:numel(ids)
    opts=num2cell(settings(n,:));c.configure(ids(n),opts{:});c.start();
    for k=1:121
        if k>1,c.tick();end
        s=c.getSnapshot();j=1+6*(k-1);
        assert(s.time_s==60*(k-1)&&sum(s.counts)==s.population&&all(isfinite(s.track(k,:))));
        assert(all(s.depth>=0,'all')&&all(s.storage>=0)&&all(s.shelterOccupancy<=s.city.shelters.capacity));
        if n==1
            delta(k,:)=[k-1 max(abs(s.depth-D.z.frames(:,:,k)),[],'all') ...
                max(abs(s.storage(:)-D.z.nodeFrames(k,:)')) nnz(s.roadState~=D.R.stateCode(k,:)) ...
                nnz(s.counts~=D.Z.counts(j,:)) abs(s.risk_person_min-D.Z.totalRisk(j)) ...
                nnz(s.shelterOccupancy(:)~=D.Z.occupancy(j,:)')];
            assert(~any(delta(k,2:end)),'Minute %d differs',k-1);
            if k<=120
                assert(isequal(s.valid,D.L.mpc.valid(k,:))&&s.selected==D.L.mpc.selected(k));
                assert(isequal(s.scores(s.valid),D.L.mpc.objective(k,s.valid)));
            end
        end
    end
    assert(~c.running);file=c.export();copyfile(file,fullfile(out,"case"+n+".csv"));
    rows(n,:)=[settings(n,:) s.cumulativeRain max(s.track(:,3)) s.track(end,5) s.arrived s.unresolved ...
        max(s.track(:,7)) s.risk_person_min s.closedRoads s.error];
    disp([string(n) ids(n) string(rows(n,7)) string(rows(n,end))])
    if n==1
        writetable(array2table(delta,'VariableNames',{'min','depth_m','storage_m3','roads','counts','risk','occupancy'}),fullfile(out,'differences.csv'));
    end
end
assert(rows(6,6)==0&&rows(1,6)>0&&rows(7,7)~=rows(1,7)&&rows(8,10)~=rows(1,10));
T=array2table(rows,'VariableNames',{'pumpPct','roadPct','off','rain_mm','peak_m','pumped_m3','arrived','unresolved','peakQueue','risk','closed','residual_m3'});
T.scenario=ids';writetable(T,fullfile(out,'cases.csv'));
end

