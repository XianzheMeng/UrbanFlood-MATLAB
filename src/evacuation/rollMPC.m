function [metrics,arrivals]=rollMPC(L,F,W,E,V,R,k)
%ROLLMPC Grouped fluid approximation over H minutes plus terminal cost.
% Within a minute a group can finish at most one road. Edge arrivals
% eligible for the next edge on the next tick. Totals retain blocked mass.
a=L.opt.ctrl; n=L.n; S=R.city.shelters; m=height(R.roads);
id=find(L.demand>0);q=L.demand(id); N=sum(q);
if N==0,metrics=zeros(1,8);arrivals=0;return;end
sink=ceil(id/n);off=(sink-1)*n;goal=off+S.node(sink);
first=E(id); change=0;
if k>1,change=sum(q(first~=L.edge(id,k-1)))/N;end
lag=L.lag(id); done=inf(size(q));risk=zeros(size(q));dist=risk;waited=risk;
remaining=risk;wait=risk;new=true(size(q));area=0;
for h=1:a.horizon_min
    t=60*(h-1);
    finish=id==goal & lag<=t & ~isfinite(done);done(finish)=lag(finish);
    area=area+sum(q(~isfinite(done)));
    e=E(id); enter=new & e>0 & lag<t+60;
    if any(enter)
        load=accumarray(e(enter),q(enter),[m,1]);
        extra=30*load./max(1,floor(R.capacity_ppm(k,:)'));
        remaining(enter)=L.length(e(enter));
        % The initial backlog is part of the current group. Avoid double count.
        wait(enter)=a.queueMultiplier*max(extra(e(enter)),W.wait(e(enter)));
        new(enter)=false;
    end
    u=find(~new & ~isfinite(done));edge=e(u);
    available=min(60,t+60-lag(u)); w=min(wait(u),available);
    wait(u)=wait(u)-w;waited(u)=waited(u)+w;
    vel=F.speed(edge,h);travel=min(remaining(u),(available-w).*vel);
    dist(u)=dist(u)+travel;remaining(u)=remaining(u)-travel;
    risk(u)=risk(u)+F.hazard(edge,h).*min(available,w+travel./max(eps,vel)+available.*(vel==0));
    move=u(remaining(u)<=1e-8);id(move)=off(move)+V(id(move));new(move)=true;
    finish=move(id(move)==goal(move));done(finish)=t+60;
end
H=60*a.horizon_min; finish=id==goal & lag<=H & ~isfinite(done);done(finish)=lag(finish);
arrivals=sum(q(isfinite(done)));loads=(L.present+accumarray(sink(isfinite(done)),q(isfinite(done)),[height(S),1]))./S.capacity;
% Remaining path integral with conditions frozen at the last forecast.
eta=max(lag,H);active=~isfinite(done);
for h=1:n
    u=find(active);if isempty(u),break;end
    finish=u(id(u)==goal(u));done(finish)=eta(finish);active(finish)=false;
    u=u(active(u));e=E(id(u));bad=e==0 | F.closed(max(e,1),end);
    stop=u(bad);done(stop)=a.penalty_s;active(stop)=false;
    u=u(~bad);e=e(~bad);d=L.length(e);w=a.queueMultiplier*W.wait(e);
    partial=~new(u);d(partial)=remaining(u(partial));w(partial)=wait(u(partial));
    dt=d./F.speed(e,end)+w;eta(u)=eta(u)+dt;dist(u)=dist(u)+d;
    risk(u)=risk(u)+dt.*F.hazard(e,end);waited(u)=waited(u)+w;
    id(u)=off(u)+V(id(u));new(u)=true;
end
assert(all(isfinite(done)));
done=min(done,a.penalty_s);[v,ix]=sort(done);tail=v(find(cumsum(q(ix))>=.95*N,1));
metrics=[area*60/(N+sum(L.present)),q'*done/N,tail,q'*risk/N,q'*dist/N,std(loads,1),change,q'*waited/N];
end

