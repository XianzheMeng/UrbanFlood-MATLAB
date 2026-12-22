function audit=verify_wave(src)
%VERIFY_WAVE Reconstruct the budgets from saved rates and frame grids.
% No time marching. The archived 30 mm experiment defines this contract.
root=fileparts(mfilename('fullpath')); old=path; cleanup=onCleanup(@()path(old));
addpath(fullfile(root,'src','hydrology'));
file=@(name)fullfile(src,name);
meta=jsondecode(fileread(file('run.json')));
files=["wave.mat","bench.mat","wave.json","surface.json","summary.csv"];
hashes=string({meta.dataHash,meta.benchHash,meta.configHash,meta.surfaceHash,meta.summaryHash});
for k=1:numel(files)
    assert(strcmp(shaRain(file(files(k))),hashes(k)),'Wave:Audit','Changed file %s',files(k));
end
D=load(file('wave.mat')); S=D.S; t=D.t;
assert(isequal(S.id,["T2";"T4";"T1";"E4";"E6";"G5"]));
audit=table;
for k=1:height(S)
    id=S.id(k); assert(strcmp(shaRain(file(id+".mat")),S.sha256(k)));
    r=load(file(id+".mat"),'s'); s=r.s; c=s.cfg;
    L=readtable(file(id+"_ledger.csv")); A=S.dx_m(k)^2;
    assert(isequal(L.Properties.VariableNames,s.ledger.Properties.VariableNames));
    assert(all(abs(L{:,:}-s.ledger{:,:})<1e-11*(1+abs(L{:,:})),'all'));
    assert(all(diff(L.time_s)==L.dt_s(2:end)) && L.time_s(end)==7200 && ...
        all(L.dt_s(2:end)>0) && all(L.dt_s<=c.dt_s));
    assert(max(L.CFL)<=c.cflLimit && max(L.solveError_m)<=c.solveTol_m && ...
        min(L.min_m)>=0 && max(L.maxSpeed_mps)<=c.maxSpeed_mps);
    assert(max(abs(L.CFL-max([L.explicitRow,L.supplyRatio,L.transport],[],2)))<1e-12);
    assert(~any(L{:,{'external_m3','drain_m3','overflow_m3','correction_m3','initial_m3'}},'all'));
    outlets=L{:,startsWith(L.Properties.VariableNames,'south')};
    assert(size(outlets,2)*S.dx_m(k)==10 && all(outlets>=0,'all'));
    Q=sum(outlets,2); assert(max(abs(Q-L.out_m3ps))<1e-11);
    V=cumsum([L.rain_m3ps L.inf_m3ps Q].*L.dt_s);
    assert(max(abs(V-[L.rain_m3 L.inf_m3 L.out_m3]),[],'all')<1e-6);
    balance=max(abs(V(:,1)-V(:,2)-V(:,3)-L.storage_m3));
    assert(balance<1e-6 && abs(V(end,1)-30000)<1e-6);
    [ok,p]=ismember(s.frameTimes,L.time_s); assert(all(ok));
    H=reshape(s.frames,[],numel(p)); mask=repelem(t.buildingMask,10/S.dx_m(k),10/S.dx_m(k));
    assert(all(H>=0,'all') && ~any(H(mask(:),:),'all'));
    frameErr=max(abs(A*sum(H,1)'-L.storage_m3(p)));
    assert(frameErr<1e-6 && all(A*sum(H>c.threshold_m)'==L.area_m2(p)));
    areaErr=abs(A*sum(s.duration_s,'all')-sum(L.dt_s.*L.area_m2));
    assert(areaErr<1e-5 && abs(max(s.peak,[],'all')-S.peak_m(k))<1e-11);
    assert(all(s.peak>=max(s.frames,[],3),'all'));
    snap=s.frames(:,:,s.frameTimes==60*c.vector_min); v=s.vector;
    assert(~any(hypot(v.u(snap<=c.wet_m),v.v(snap<=c.wet_m))) && ...
        all(v.flux.*v.head>=0) && ~any(v.flux(v.faceDepth==0)));
    if id=="T1", assert(isequaln(s,D.focus)); end
    if id=="G5", assert(isequaln(s,D.fine)); end
    audit=[audit;table(id,height(L)-1,numel(p),balance,frameErr,areaErr,...
        'VariableNames',{'id','steps','frames','maxResidual_m3','maxFrame_m3','areaTime_m2s'})]; %#ok<AGROW>
end
B=load(file('bench.mat'));
for pair={"original","disks","extra"}
    name=pair{1}; items=B.(name);
    for k=1:numel(items)
        a=items{k}; s=a.s; L=s.ledger;
        dx=diff(a.x(1:2)); err=abs(s.frames(:,:,end)-a.exact);
        assert(max(abs(diff(L.storage_m3)))<1e-12 && max(diff(L.potential_m4))<=1e-16 && ~any(L.manningFaces));
        assert(abs(sum(a.exact,'all')*dx^2/a.mass-1)<1e-3);
        if name=="original", T=D.G0; elseif name=="disks", T=D.G; else, T=D.check; end
        assert(abs(T.relL1(k)-sum(err,'all')*dx^2/a.mass)<1e-12 && ...
            abs(T.linf_m(k)-max(err,[],'all'))<1e-12);
    end
end
obs=readtable(file('kirstetter.csv'));
for k=1:numel(B.flumes)
    s=B.flumes{k}; L=s.ledger; f=D.F(k,:); a=s.cfg.flume;
    assert(f.obs_s==obs.obs_t10_s(f.caseID) && f.obs_gps==obs.obs_gps(f.caseID));
    target=f.rain_mmph/3.6e6*a.length_m/hypot(1,f.slope)*a.width_m/10;
    p=find(L.out_m3ps>=target,1);
    frac=(target-L.out_m3ps(p-1))/(L.out_m3ps(p)-L.out_m3ps(p-1));
    assert(abs(f.model_s-L.time_s(p-1)-frac*L.dt_s(p))<1e-8);
end
fprintf('Verified %d city steps and %d grids, 11 analytical runs and 6 flumes.\n',...
    sum(audit.steps),sum(audit.frames));
end
