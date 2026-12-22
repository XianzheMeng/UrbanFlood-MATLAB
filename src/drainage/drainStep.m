function [h,v,on,b]=drainStep(h,v,on,g,dt)
%DRAINSTEP One accepted coupling interval. Ground depths at the 26 connectors
% only, in m. All transfer fields except q and head are volumes in m^3.
d=g.cfg;
assert(all(size(h)==[26 1]) && isequal(size(h),size(v)) && all(isfinite(h) & h>=0) && ...
    all(v>=0 & v<=g.cap) && isfinite(dt) && dt>0,'Drain:State','Invalid incoming state.');
capture=grateFlow(h,d.perimeter_m,d.clearArea_m2,d.weir,d.orifice,g.gravity);
x=min(min(dt*g.open.*capture,g.A*h),g.cap-v);
on=(g.pump>0) && (v(26)>=g.on || (on && v(26)>g.off));
p=min(dt*g.pump*on,v(26));
u=v+x; u(26)=u(26)-p;
H=g.z+u./g.area; i=g.i; j=g.j;
jump=H(i)-H(j);
wet=max(0,max(H(i),H(j))-max(g.z(i),g.z(j)));
q=g.active.*g.Q.*min(1,wet./g.diam).*sign(jump).*min(1,sqrt(abs(jump)./g.sigma));
% A shared factor preserves equal and opposite transfers at both ends.
K=abs(q)./max(abs(jump),realmin);
rate=g.from*max(q,0)+g.to*max(-q,0); den=g.touch*K;
r=ones(26,1); a=rate>0;
r(a)=min(1,d.stockLimit*u(a)./(dt*rate(a)));
a=den>0; r(a)=min(r(a),d.headLimit*g.area(a)./(dt*den(a)));
scale=min(r(i),r(j)); q=q.*scale;
z=u+dt*(g.B*q);
y=max(0,z-g.cap); v=min(z,g.cap);
% Subtract the identical stored volume before adding any return.
h=(g.A*h-x+y)/g.A;
assert(all(v>=0 & h>=0 & isfinite(v) & isfinite(h)) && all(abs(q)<=g.Q+1e-12) && ...
    all(jump.*q>=0),'Drain:Flux','Capacity, direction or positivity failure.');
b=struct('x',x,'y',y,'pump',p,'q',q,'head',jump,'limited',nnz(scale<1 & q~=0));
end
