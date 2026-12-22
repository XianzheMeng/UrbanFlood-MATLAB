function [dh,flow,C,velocity]=routeSurface(H,m,c,dt)
%ROUTESURFACE Explicit volume transfer after sources, one face one flux.
% H,dh in m, flow in m^3/s, C dimensionless, velocity in m/s (outgoing).
h=H(m.u);
[q,power]=slopeFlux(h,m.a,m.b);
gate=c.gate_mps*max(0,m.drop+(h-H(m.v)));
limited=gate<=q & gate>0;
q=min(q,gate);
Q=q.*m.w;
% Sensitivity of each outgoing and incoming face wrt its local cell depth.
cap=m.w.*limited*c.gate_mps;
grad=power.*Q./max(h,realmin);
grad(limited)=cap(limited);
rate=m.from*Q;
deriv=m.from*grad+m.to*cap;
o=m.out; flow=0;
if ~strcmp(c.boundary,'closed')
    [qo,p]=slopeFlux(H(o),m.aOut,m.bOut);
    slope=p*qo/max(H(o),realmin);
    if strcmp(c.boundary,'stage')
        maxQ=c.gate_mps*max(0,m.z(o)+H(o)-c.stage_m);
        if maxQ<qo, qo=maxQ; slope=c.gate_mps*(qo>0); end
    end
    flow=qo*m.widthOut;
    rate(o)=rate(o)+flow; deriv(o)=deriv(o)+slope*m.widthOut;
end
C=dt/m.A*max(max(deriv),max(rate./max(H,realmin)));
dh=full((dt/m.A)*(m.inc*Q)); dh(o)=dh(o)-dt/m.A*flow;
u=m.from*(m.east.*q); v=m.from*(m.north.*q);
v(o)=v(o)-flow/m.widthOut;
velocity=[u v]./max(H,realmin);
end
