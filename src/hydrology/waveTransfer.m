function [next,d,V]=waveTransfer(H,m,c,dt)
%WAVETRANSFER Conservative IMEX update. H is the source-updated depth (m).
% Each shared face has one signed flux. Diagnostics at dt=0 use the
% instantaneous constitutive relation, without advancing the state.
a=dt/m.A; hu=H(m.u); hv=H(m.v);
depth=max(hu,hv-m.drop);
head=m.drop+(hu-hv);
slope=head./m.len;
cross=m.cross*(slope.*(depth>0));
grad=sqrt(slope.^2+cross.^2);
DM=depth.^(5/3)./(m.nface.*sqrt(max(grad,c.slopeFloor)));
DL=m.visc*depth.^3;
% On level beds the viscous flux has an exact Kirchhoff potential b*h^4/4.
% Factor its divided difference to avoid cancellation at equal depths.
if ~isfield(c,'flatDonor') || ~c.flatDonor
    flat=m.drop==0; x=hu(flat); y=hv(flat);
    DL(flat)=(m.visc/4)*(x+y).*(x.^2+y.^2);
end
K=(m.w./m.len).*min(DM,DL);
implicit=a*K>c.explicitEdge;
Q=K.*head; Q(implicit)=0;
i=m.out; S=c.outletSlope;
if strcmp(c.boundary,'closed'), S=0;
elseif strcmp(c.boundary,'stage'), S=max(0,(m.z(i)+H(i)-c.stage_m)/m.outDist);
end
D=min(H(i).^(5/3)./(m.nOut.*sqrt(max(S,c.slopeFloor))),m.visc*H(i).^3);
out=m.widthOut*D.*S;
rate=m.from*max(Q,0)+m.to*max(-Q,0); rate(i)=rate(i)+out;
ratio=a*max(rate./max(H,realmin));
row=a*max(m.touch*(K.*~implicit));
trial=H+full(a*(m.inc*Q)); trial(i)=trial(i)-a*out;
err=0;
if any(implicit) && ratio<=c.cflLimit
    % Solve only on the stiff subgraph. Work with increments to avoid
    % subtracting nearly equal absolute elevations after a linear solve.
    u=m.u(implicit); v=m.v(implicit); idx=find(m.touch*double(implicit));
    p=zeros(size(H)); p(idx)=1:numel(idx);
    x=p(u); y=p(v); w=a*K(implicit); n=numel(idx);
    L=sparse([x;y;x;y],[x;y;y;x],[w;w;-w;-w],n,n);
    jump=m.drop(implicit)+(trial(u)-trial(v));
    rhs=accumarray([x;y],[-w.*jump;w.*jump],[n 1]);
    change=(speye(n)+L)\rhs;
    Q(implicit)=K(implicit).*(jump+(change(x)-change(y)));
    next=H+full(a*(m.inc*Q)); next(i)=next(i)-a*out;
    err=max(abs(next(idx)-trial(idx)-change));
else
    next=trial;
end
speed=Q./max(m.w.*depth,realmin);
edgeSpeed=out./max(m.widthOut*H(i),realmin);
maxU=max([abs(speed);edgeSpeed]);
transport=dt*max([abs(speed)./m.len;edgeSpeed/(2*m.outDist)]);
d=struct('C',max([ratio row transport]),'ratio',ratio,'row',row,'adv',transport,...
    'out',sum(out),'byOutlet',out,'vmax',maxU,'stiff',nnz(implicit),'error',err,'mann',nnz(DM<DL));
if nargout>2
    % Average opposite normal components, including zero at closed faces.
    U=0.5*(m.touch*(m.east.*speed)); W=0.5*(m.touch*(m.north.*speed));
    W(i)=W(i)-edgeSpeed/2;
    U(H<=c.wet_m)=0; W(H<=c.wet_m)=0;
    V=struct('u',reshape(full(U),m.shape),'v',reshape(full(W),m.shape),...
        'flux',Q,'faceDepth',depth,'head',head);
end
end
