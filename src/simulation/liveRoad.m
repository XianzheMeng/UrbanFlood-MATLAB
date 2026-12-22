function X=liveRoad(X,B)
%LIVEROAD Instantaneous diagnostic flux and road-state hysteresis.
[~,~,vel]=waveTransfer(X.h,B.m,B.c,0);k=X.k;R=X.R;c=B.roads;
[d,u]=roadMetrics(B.city,X.h,vel,c);names=string(c.states);
R.depth_m(k,:)=d';R.speed_mps(k,:)=u';
for i=1:numel(d)
    prev=1;if k>1,prev=R.stateCode(k-1,i);end
    [tier,frac]=stateStep(d(i),u(i),names(prev),X.time-X.changed(i),c);
    code=find(names==tier);if prev~=code,X.changed(i)=X.time;end
    R.stateCode(k,i)=code;
    R.capacity_ppm(k,i)=R.roads.capacity_persons_per_min(i)*c.walkFactor(code)*c.widthFactor(code)*(X.settings.roadPercent/100);
    R.walk_mps(k,i)=R.roads.freeSpeed_mps(i)*c.walkFactor(code);
    assert(abs(frac-c.walkFactor(code)*c.widthFactor(code))<1e-12);
end
X.R=R;
end
