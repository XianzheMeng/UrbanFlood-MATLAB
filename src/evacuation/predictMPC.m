function F=predictMPC(R,c,a,k,rain)
%PREDICTMPC Causal linear nowcast. h in m, u in m/s, rain in mm/h.
j=max(1,k-a.trend_min); span=max(1,k-j); lead=0:a.horizon_min;
if isfield(a,'damping_min')
    % Integrate a slope decaying exponentially on the observation time scale.
    tau=a.damping_min; assert(tau>0);
    lead=tau*(-expm1(-lead/tau));
end
dr=(rain(k)-rain(j))/span;
F.rain=max(0,rain(k)+dr*lead)*a.rainScale;
% Rain persistence already enters the observed slope. Only its innovation
% adds storage, at unit runoff, with mm/h converted to m per minute.
innov=[0 cumsum(F.rain(2:end)-rain(k))/60000];
d=R.depth_m(k,:)';v=R.speed_mps(k,:)';
F.h=max(0,d+(d-R.depth_m(j,:)')/span*lead+innov);
F.u=max(0,v+(v-R.speed_mps(j,:)')/span*lead);
code=1+(F.h>=R.cfg.depth_m(1))+(F.h>=R.cfg.depth_m(2))+(F.h>=R.cfg.depth_m(3));
code=max(code,1+2*(F.u>=R.cfg.speed_mps(1))+(F.u>=R.cfg.speed_mps(2)));
code=max(code,R.stateCode(k,:)'); % no speculative reopening
F.closed=code==4;
F.speed=min(R.roads.freeSpeed_mps.*R.cfg.walkFactor(code),c.reference_mps./(1+c.fit.b*F.h.^c.fit.p));
F.hazard=F.h/c.depthScale_m+F.u/c.speedScale_mps;
end

