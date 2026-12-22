function s=coupledRun(t,f,c,d,g)
%COUPLEDRUN Explicitly couple surface diffusion-wave and sewer storage.
% One volume is transferred from each inlet cell into the matching node.
m=waveMesh(t,c); A=m.A; dt0=c.dt_s; time=0; h=zeros(numel(t.Z),1); v=zeros(26,1); on=false;
frames=0:c.frame_s:c.end_s; s.frameTimes=frames; s.frames=zeros([m.shape numel(frames)]);
s.nodeFrames=zeros(numel(frames),26); s.pumpFrames=zeros(numel(frames),1);
names={'time_s','dt_s','rain_m3','inf_m3','surfaceOut_m3','capture_m3','return_m3',...
    'pump_m3','pipeNet_m3','storage_m3','totalResidual_m3','surfaceResidual_m3',...
    'networkResidual_m3','maxC','minSurface_m','maxNodeV_m3','pumpOn','rejected',...
    'overflow_m3','capture_m3ps','return_m3ps'};
rows=zeros(ceil(c.end_s/dt0)+1,numel(names)); k=1; frame=2; base=0;
s.frames(:,:,1)=reshape(h,m.shape); s.nodeFrames(1,:)=v; total=[0 0 0 0 0 0 0];
while time<c.end_s
    dt=min(dt0,frames(frame)-time); rejected=0;
    while true
rain=rainGrid(f,time,time+dt)/1000; rv=A*sum(rain,'all');
        input=rain(:)+m.R*rain(:); input(m.roof)=0;
        available=h+input; infil=min(available,hortonDepth(m.f0,m.fc,c.decay_hr,time,dt));
        [trial,wd]=waveTransfer(available-infil,m,c,dt);
        hc=trial(g.cell); [hc2,v2,on,b]=drainStep(hc,v,on,g,dt);
        next=trial; next(g.cell)=hc2;
        if wd.C<=c.cflLimit && min(next)>=0 && wd.error<=c.solveTol_m, break; end
        dt=dt/2; rejected=rejected+1; assert(dt>=c.minStep_s,'Drain:Step','Step rejected.');
    end
    time=time+dt; h=next; v=v2; k=k+1;
    cap=sum(b.x); ret=sum(b.y); pump=b.pump; qnet=dt*sum(b.q);
infv=A*sum(infil,'all'); sout=dt*wd.out; vol=A*sum(h);
    total=total+[rv infv sout cap pump ret qnet];
    surfaceResidual=total(1)-total(2)-total(3)-total(4)+total(6)-vol;
networkResidual=total(4)-total(5)-total(6)-sum(v);
    totalResidual=surfaceResidual+networkResidual;
    assert(abs(totalResidual)<c.absTol_m3 && min(h)>=0 && min(v)>=0,...
        'Drain:Budget','Mass error at %.3g s.',time);
    rows(k,:)=[time dt rv infv sout cap ret pump qnet vol+sum(v) totalResidual ...
        surfaceResidual networkResidual wd.C min(h) max(v) on rejected sum(b.y) cap/dt ret/dt];
    if time==frames(frame)
        s.frames(:,:,frame)=reshape(h,m.shape);s.nodeFrames(frame,:)=v;s.pumpFrames(frame)=on;frame=frame+1;
    end
end
s.ledger=array2table(rows(1:k,:),'VariableNames',names);
s.nodeLedger=array2table(s.nodeFrames,'VariableNames',compose('node%02d',1:26));
s.pump=s.pumpFrames;s.cfg=d;s.g=g;
assert(max(abs(s.ledger.totalResidual_m3))<c.absTol_m3 && all(s.ledger.minSurface_m>=0));
end
