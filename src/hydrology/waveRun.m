function s=waveRun(t,f,c,initial)
%WAVERUN Finite-volume diffusion wave on rectangular ground cells.
% Input clock in seconds. Rain in mm, output water depth in m.
m=waveMesh(t,c); A=m.A;
if nargin<4, initial=zeros(m.shape); end
assert(isequal(size(initial),m.shape,f.shape) && all(initial(:)>=0 & isfinite(initial(:))) ...
    && ~any(initial(m.roof)),'Wave:Initial','Invalid initial water.');
assert(c.dt_s>0 && c.minStep_s>0 && c.end_s>0 && c.frame_s>0 && ...
    mod(c.end_s,c.frame_s)==0,'Wave:Clock','Invalid clock.');
time=0; h=initial(:); base=A*sum(h); area=A*numel(m.active);
peak=h; when=zeros(size(h)); duration=when;
s.frameTimes=0:c.frame_s:c.end_s;
frames=zeros([m.shape numel(s.frameTimes)]); frames(:,:,1)=initial;
names={'time_s','dt_s','rejected','initial_m3','rain_m3','external_m3','inf_m3','drain_m3',...
    'out_m3','overflow_m3','storage_m3','correction_m3','residual_m3','absError_m3','relative',...
    'rain_m3ps','inf_m3ps','out_m3ps','CFL','maxSpeed_mps','min_m','mean_m','max_m','area_m2',...
    'roof_m3','wet_m2','peakCell','explicitRow','supplyRatio','transport','implicitFaces',...
    'solveError_m','manningFaces','potential_m4'};
for outlet=1:numel(m.out)
    names{end+1}=sprintf('south%d_m3ps',outlet); %#ok<AGROW>
end
rows=zeros(ceil(c.end_s/c.dt_s)+1,numel(names)); k=1;
[mx,ii]=max(h);
rows(1,[4 11 21:24 26 27 34])=[base base min(h(m.active)) base/area mx ...
    A*nnz(h>c.threshold_m) A*nnz(h>c.wet_m) ii A*sum(h.*(m.z+h/2))];
tot=zeros(1,4); j=2;
while time<c.end_s
    gap=s.frameTimes(j)-time;
    dt=min(c.dt_s,gap); rejects=0;
    while true
        rain=rainGrid(f,time,time+dt)/1000;
        rv=A*sum(rain(:)); roof=A*sum(rain(m.roof));
        input=rain(:)+m.R*rain(:); input(m.roof)=0;
        assert(abs(A*sum(input)-rv)<=c.absTol_m3 && all(input>=0),'Wave:Roof','Invalid roof mass.');
        available=h+input;
        infil=min(available,hortonDepth(m.f0,m.fc,c.decay_hr,time,dt));
        [next,d]=waveTransfer(available-infil,m,c,dt);
        assert(all(isfinite(next)) && isfinite(d.C) && isfinite(d.vmax) && d.error<=c.solveTol_m,...
            'Wave:Solve','Invalid solution at t=%.12g.',time);
        if d.C<=c.cflLimit && min(next)>=0, break; end
        dt=dt/2; rejects=rejects+1;
        assert(dt>=c.minStep_s,'Wave:Step','t=%.9g, C=%.5g, min h=%.3g.',time,d.C,min(next));
    end
    assert(d.vmax<=c.maxSpeed_mps,'Wave:Speed','Speed %.6g m/s at t=%.6g.',d.vmax,time);
    if dt==gap, time=s.frameTimes(j); else, time=time+dt; end
    h=next; k=k+1;
    iv=A*sum(infil); vol=A*sum(h); tot=tot+[rv iv dt*d.out roof];
    res=base+tot(1)-tot(2)-tot(3)-vol;
    rel=abs(res)/max(c.scaleFloor_m3,base+tot(1));
    assert(abs(res)<=c.absTol_m3 && rel<=c.relTol,'Wave:Budget','Mass error at t=%.9g.',time);
    new=h>peak; peak(new)=h(new); when(new)=time;
    duration=duration+dt*(h>c.threshold_m); [mx,ii]=max(h);
    if k>size(rows,1), rows(2*k,end)=0; end
    rows(k,:)=[time dt rejects base tot(1) 0 tot(2) 0 tot(3) 0 vol 0 res abs(res) rel ...
        rv/dt iv/dt d.out d.C d.vmax min(h(m.active)) vol/area mx A*nnz(h>c.threshold_m) ...
        tot(4) A*nnz(h>c.wet_m) ii d.row d.ratio d.adv d.stiff d.error d.mann A*sum(h.*(m.z+h/2)) d.byOutlet'];
    if time==s.frameTimes(j), frames(:,:,j)=reshape(h,m.shape); j=j+1; end
end
s.ledger=array2table(rows(1:k,:),'VariableNames',names);
s.cfg=c; s.frames=frames; s.peak=reshape(peak,m.shape);
s.peakTime_s=reshape(when,m.shape); s.duration_s=reshape(duration,m.shape);
snap=find(s.frameTimes==60*c.vector_min,1);
if ~isempty(snap)
    state=frames(:,:,snap); [~,~,s.vector]=waveTransfer(state(:),m,c,0);
end
assert(all(s.peak>=max(s.frames,[],3),'all') && max(duration)<=c.end_s+1e-7,'Wave:Peak','Invalid map.');
end
