function [D,V,avg,peak]=roadMetrics(city,H,vel,c)
%ROADMETRICS One column per metric. Intersection cells belong to every incident edge.
r=city.roads; n=height(r); D=zeros(n,1); V=D; avg=D; peak=D;
for k=1:n
    cells=r.gridCells{k};
    x=H(cells); y=hypot(vel.u(cells),vel.v(cells));
    D(k)=quantile(x,c.percentile); V(k)=max(y);
    avg(k)=mean(x); peak(k)=max(x);
end
end
