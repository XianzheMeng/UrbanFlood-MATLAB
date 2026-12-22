function [G,disks]=waveDisk(c,w)
%WAVEDISK Radial free boundary. Exact in the viscous branch on a flat bed.
% Compare cell averages with 24x24 midpoint quadrature, including dry cells.
c.boundary='closed'; c.dt_s=w.gridStep_s; c.end_s=w.gridEnd_s;
c.frame_s=c.end_s; c.vector_min=-1;
b=c.gravity_mps2/(3*c.nu_m2ps); T=w.gridStart_s;
R=w.radius_m; H=(3*R^2/(16*b*T))^(1/3);
mass=3*pi*R^2*H/4;
G=table; disks=cell(numel(w.gridCounts),1);
for k=1:numel(w.gridCounts)
    n=w.gridCounts(k); dx=w.domain_m/n; x=((1:n)-.5)*dx-w.domain_m/2;
    [t,f]=waveBox(zeros(n),dx,dx,0,.025);
    ratio=1+c.end_s/T; R1=R*ratio^(1/8);
    assert(R1<w.domain_m/2);
    init=average(x,dx,R,H);
    exact=average(x,dx,R1,H*ratio^(-1/4));
    timer=tic; s=waveRun(t,f,c,init); runtime=toc(timer);
    L=s.ledger; simulated=s.frames(:,:,end);
    assert(max(L.manningFaces)==0 && max(diff(L.potential_m4))<1e-16,...
        'Wave:Disk','Wrong branch or energy gain.');
    assert(max(abs(simulated-rot90(simulated)),[],'all')<1e-11);
    err=sum(abs(simulated-exact),'all')*dx^2/mass;
    qerr=abs(sum(init,'all')*dx^2/mass-1);
    G=[G;table(n,dx,err,qerr,max(abs(simulated-exact),[],'all'),runtime,max(L.CFL),...
        max(L.absError_m3),sum(L.rejected),max(L.manningFaces),...
        'VariableNames',{'n','dx_m','relL1','initQuadrature','linf_m','runtime_s','maxC',...
        'maxBalance_m3','retries','manningFaces'})]; %#ok<AGROW>
    disks{k}=struct('x',x,'s',s,'exact',exact,'R1',R1,'mass',mass);
    fprintf('Disk %d: rel L1 %.5f, %.2f s\n',n,err,runtime);
end
G.order=[NaN;diff(log(G.relL1))./diff(log(G.dx_m))];
assert(all(diff(G.relL1)<0),'Wave:Disk','Grid error did not decrease.');
end

function h=average(x,dx,R,H)
q=24; offsets=(((1:q)-.5)/q-.5)*dx;
h=zeros(numel(x),numel(x));
for i=offsets
    for j=offsets
        h=h+max(0,1-((x+i).^2+(x'+j).^2)/R^2).^(1/3);
    end
end
h=h*H/q^2;
end
