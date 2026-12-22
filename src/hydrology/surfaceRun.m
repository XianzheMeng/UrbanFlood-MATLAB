function s=surfaceRun(t,f,c,initial)
%SURFACERUN Conservative slope routing on a fixed grid, time in seconds.
% t: city terrain; f: compiled rain; c: surface config; initial: optional h (m).
% Stores every accepted step in an accounting table and regular map frames.
m=runoffMesh(t,c); n=numel(m.z); A=m.A;
route=@routeSurface;
if isfield(c,'routing')
    assert(ismember(string(c.routing),["downhill","reversible"]),'Runoff:Routing','Invalid routing.');
    if strcmp(c.routing,'reversible'), route=@routeReversible; end
end
if nargin<4, initial=zeros(m.shape); end
assert(isequal(size(initial),m.shape,f.shape) && all(initial(:)>=0 & isfinite(initial(:))) && ...
    ~any(initial(m.roof)),'Runoff:Initial','Check initial depths and grid alignment.');
assert(c.end_s>0 && c.dt_s>0 && c.frame_s>0 && mod(c.end_s,c.frame_s)==0 && ...
    c.threshold_m>=0 && c.minStep_s>0,'Runoff:Clock','Invalid clock or threshold.');
h=initial(:); peak=h; peakTime=zeros(n,1); duration=peakTime;
frameTimes=0:c.frame_s:c.end_s;
frames=zeros([m.shape numel(frameTimes)]); frames(:,:,1)=initial;
frame=2; volume0=A*sum(h); area=A*numel(m.active);
% Never combine internal roof transfers with external input totals.
names={'time_s','dt_s','rejected','initial_m3','rain_m3','external_m3','inf_m3','drain_m3',...
    'out_m3','overflow_m3','storage_m3','correction_m3','residual_m3','absError_m3','relative',...
    'rain_m3ps','inf_m3ps','out_m3ps','CFL','maxSpeed_mps','min_m','mean_m','max_m','area_m2',...
    'roof_m3','wet_m2','peakCell'};
rows=zeros(ceil(c.end_s/c.dt_s)+1,numel(names));
[hi,pk]=max(h);
rows(1,[4 11 21:24 26 27])=[volume0 volume0 min(h(m.active)) volume0/area hi ...
    A*nnz(h>c.threshold_m) A*nnz(h>c.wet_m) pk];
time=0; k=1; totals=zeros(1,4);
while time<c.end_s
    dt=min(c.dt_s,frameTimes(frame)-time);
    rejected=0;
    while true
        d=rainGrid(f,time,time+dt)/1000;
        rain=A*sum(d(:)); roof=A*sum(d(m.roof));
        input=d(:)+m.R*d(:); input(m.roof)=0;
        assert(abs(A*sum(input)-rain)<=c.absTol_m3,'Runoff:RoofMass','Roof water lost.');
        available=h+input;
        infiltrated=min(available,hortonDepth(m.f0,m.fc,c.decay_hr,time,dt));
        H=available-infiltrated;
        [dh,out,C,v]=route(H,m,c,dt);
        assert(isfinite(C),'Runoff:Finite','Non-finite CFL at %.9g s.',time);
        if C<=c.cflLimit, break; end
        dt=dt/2; rejected=rejected+1;
        assert(dt>=c.minStep_s,'Runoff:Step','Unstable at %.9g s.',time);
    end
    h=H+dh; time=time+dt; k=k+1;
    vmax=sqrt(max(v(:,1).^2+v(:,2).^2));
    assert(all(isfinite(h) & h>=0) && all(isfinite(v(:))) && vmax<=c.maxSpeed_mps,...
        'Runoff:State','Depth or velocity invalid at %.9g s.',time);
    infVol=A*sum(infiltrated); storage=A*sum(h);
    totals=totals+[rain infVol out*dt roof];
    residual=volume0+totals(1)-totals(2)-totals(3)-storage;
    rel=abs(residual)/max(c.scaleFloor_m3,volume0+totals(1));
    assert(abs(residual)<=c.absTol_m3 && rel<=c.relTol,'Runoff:Balance',...
        'Mass error %.12g m3 at %.9g s.',residual,time);
    update=h>peak; peak(update)=h(update); peakTime(update)=time;
    duration=duration+dt*(h>c.threshold_m);
    [hi,pk]=max(h);
    if k>size(rows,1), rows(2*k,numel(names))=0; end
    rows(k,:)=[time dt rejected volume0 totals(1) 0 totals(2) 0 totals(3) 0 storage 0 ...
        residual abs(residual) rel rain/dt infVol/dt out C vmax min(h(m.active)) ...
        storage/area hi A*nnz(h>c.threshold_m) totals(4) A*nnz(h>c.wet_m) pk];
    if time==frameTimes(frame)
        frames(:,:,frame)=reshape(h,m.shape);
        frame=frame+1;
    end
end
s.ledger=array2table(rows(1:k,:),'VariableNames',names);
s.cfg=c; s.scenario=f.spec; s.active_m2=area;
s.peak=reshape(peak,m.shape); s.peakTime_s=reshape(peakTime,m.shape);
s.duration_s=reshape(duration,m.shape); s.frames=frames; s.frameTimes=frameTimes;
% Re-evaluate diagnostic velocities at the exact post-update snapshot.
j=find(frameTimes==c.vector_min*60,1);
if ~isempty(j)
    snap=frames(:,:,j);
    [~,~,~,v]=route(snap(:),m,c,0);
    s.u=reshape(v(:,1),m.shape); s.v=reshape(v(:,2),m.shape);
end
assert(all(s.peak>=max(frames,[],3),'all') && max(duration)<=c.end_s && ...
    all(s.ledger.area_m2<=area) && all(s.ledger.max_m>=s.ledger.mean_m-1e-12),...
    'Runoff:Summary','Stored diagnostics disagree.');
end
