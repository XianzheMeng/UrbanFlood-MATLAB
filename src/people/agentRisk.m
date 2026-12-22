function [score,exposure]=agentRisk(d,v,group,dt,c)
%AGENTRISK Teaching proxy in weighted minutes. No probabilities or casualties.
assert(all(d>=0 & v>=0 & isfinite(d+v)) && dt>=0,'Agent:Hazard','Invalid exposure.');
exposure=dt*double(d>0 | v>0);
score=(dt/60).*c.riskFactor(group).*(d/c.depthScale_m+v/c.speedScale_mps);
end
