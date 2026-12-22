function [comparison,rise]=flumeCheck(c,source)
%FLUMECHECK Published flume observations vs two resistance closures.
% Use nominal rainfall first. The paper's calibrated effective rain is separate.
obs=readtable(source); a=c.flume;
comparison=table; rise=table;
for eff=[false true]
    for k=1:height(obs)
        S=obs.slope(k); I=obs.target_mmph(k);
        if eff, I=obs.eff_mmph(k); end
        r=I/3.6e6; L=a.length_m/sqrt(1+S^2); dx=L/a.nx;
        dt=a.dt_s; t=(0:dt:a.duration_s)'; A=sqrt(S)/a.roughness;
        for mixed=[false true]
            B=[]; model="Manning";
            if mixed, B=c.gravity_mps2*S/(3*c.nu_m2ps); model="Composite"; end
            h=zeros(a.nx,1); out=zeros(size(t)); maxC=0; total=0;
            for j=2:numel(t)
                h=h+r*dt;
                q=slopeFlux(h,A,B);
                limit=c.gate_mps*max(0,S*dx-diff(h));
                q(1:end-1)=min(q(1:end-1),limit);
                maxC=max(maxC,dt/dx*max(3*q./h));
                h=h+(dt/dx)*([0;q(1:end-1)]-q);
                assert(min(h)>=0 && maxC<=c.cflLimit,'Runoff:Flume','Invalid flume step.');
                total=total+q(end)*dt;
                out(j)=q(end)*a.width_m*a.water_kgm3*1000;
            end
            assert(abs(sum(h)*dx+total-r*L*t(end))<1e-10,'Runoff:FlumeMass','Flume residual.');
            % Define onset relative to each modeled plateau, as in the experiment.
            steady=r*L*a.width_m*a.water_kgm3*1000; target=0.1*steady;
            j=find(out>=target,1);
            t10=t(j-1)+dt*(target-out(j-1))/(out(j)-out(j-1));
            early=(0.1*r*L/A)^(3/5)/r;
            if mixed, early=max(early,(0.1*r*L/B)^(1/3)/r); end
            comparison=[comparison;table(k,eff,model,I,S,obs.obs_t10_s(k),t10,early,t10-obs.obs_t10_s(k),...
                obs.obs_gps(k),out(end),steady,maxC,'VariableNames',{'caseID','effective','model','rain_mmph',...
                'slope','obs10_s','model10_s','earlySolution_s','error_s','obs_gps','model_gps','balance_gps','maxC'})]; %#ok<AGROW>
            ii=1:round(1/dt):numel(t);
            rise=[rise;table(repmat(k,numel(ii),1),repmat(eff,numel(ii),1),repmat(model,numel(ii),1),...
                t(ii),out(ii),'VariableNames',{'caseID','effective','model','time_s','out_gps'})]; %#ok<AGROW>
        end
    end
end
end
