function W=routeForecast(R,c,o,k,queue)
%ROUTEFORECAST Only current and earlier frames. Return all weights in seconds.
r=R.roads; j=max(1,k-o.trendFrames); elapsed=max(1,R.time_s(k)-R.time_s(j));
h=R.depth_m(k,:)'; v=R.speed_mps(k,:)';
dh=max(0,(h-R.depth_m(j,:)')/elapsed); dv=max(0,(v-R.speed_mps(j,:)')/elapsed);
limit=inf(size(h)); rising=dh>0;
limit(rising)=(R.cfg.depth_m(3)-h(rising))./dh(rising);
rising=dv>0;
limit(rising)=min(limit(rising),(R.cfg.speed_mps(2)-v(rising))./dv(rising));
limit(limit>o.forecast_s)=Inf;
closed=R.stateCode(k,:)'==4; limit(closed)=0;
spd=min(R.walk_mps(k,:)',c.reference_mps./(1+c.fit.b*h.^c.fit.p));
travel=inf(size(h)); travel(~closed)=r.length_m(~closed)./spd(~closed);
hazard=h/c.depthScale_m+v/c.speedScale_mps;
risk=zeros(size(h));risk(~closed)=travel(~closed).*hazard(~closed)*o.riskWeight;
slots=floor(R.capacity_ppm(k,:)');
wait=60*queue(:)./max(1,slots); wait(closed)=0;
safe=travel+risk; total=safe+o.queueWeight*wait;
% Guard both a reference transit time and measured backlog, before entry.
forbid=closed | travel+wait+o.guard_s>=limit;
total(forbid)=Inf;
% Predict progressive slowdowns with the same entry bands as Phase 6.
% Use the slow end of the configured speed distribution. Once a threshold
% is crossed within the horizon, assume it cannot relax during this transit.
minSpeed=c.reference_mps*min(c.speedFactor)*(1-c.speedNoise);
progress=zeros(size(h)); finish=inf(size(h));
for sec=0:60:o.forecast_s-60
    a=h+dh*sec; b=v+dv*sec;
    tier=1+(a>=R.cfg.depth_m(1))+(a>=R.cfg.depth_m(2))+(a>=R.cfg.depth_m(3));
    tier=max(tier,1+2*(b>=R.cfg.speed_mps(1))+(b>=R.cfg.speed_mps(2)));
    factor=min([R.cfg.walkFactor(tier),R.walk_mps(k,:)'/c.reference_mps,...
        1./(1+c.fit.b*a.^c.fit.p)],[],2);
    vel=minSpeed*factor;
    active=max(0,sec+60-max(sec,wait));
    after=progress+active.*vel;
    done=after>=r.length_m & ~isfinite(finish) & vel>0;
    finish(done)=max(sec,wait(done))+(r.length_m(done)-progress(done))./vel(done);
    progress=after;
end
% Under a finite predicted cutoff, require a completed traversal within it.
strict=closed | (isfinite(limit) & (finish+o.guard_s>=limit));
W=struct('strict',strict,'finish',finish,'travel',travel,'risk',risk,'wait',wait,'safe',safe,'total',total,...
    'limit',limit,'forbid',forbid,'closed',closed);
end

