function [dh,flow,C,velocity]=routeReversible(H,m,c,dt)
%ROUTEREVERSIBLE Directed bed-slope runoff with local water-level equalization.
% A low cell may send only its excess above the adjacent higher water level.
% Flat ground exchanges by the level difference in either direction.
hu=H(m.u); hv=H(m.v);
[q,p]=slopeFlux(hu,m.a,m.b);
head=m.drop+(hu-hv);
% Positive = original direction. For a reversed gradient q is negative.
free=head>0 & c.gate_mps*head>q & m.drop>0;
q(~free)=c.gate_mps*head(~free);
Q=q.*m.w;
% A level-limited flux depends on both ends. Count even the zero-head tie.
both=m.w*c.gate_mps;
both(free)=0;
grad=p.*Q./max(hu,realmin);
grad(~free)=both(~free);
pos=max(Q,0); neg=max(-Q,0);
rate=m.from*pos+m.to*neg;
deriv=m.from*grad+m.to*both;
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
% Compute direction only at the actual donor. Opposite flows may cancel.
forward=max(q,0); reverse=min(q,0);
u=m.from*(m.east.*forward)+m.to*(m.east.*reverse);
v=m.from*(m.north.*forward)+m.to*(m.north.*reverse);
v(o)=v(o)-flow/m.widthOut;
velocity=[u v]./max(H,realmin);
end
