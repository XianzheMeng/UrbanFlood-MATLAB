function audit = verify_surface(src)
%VERIFY_SURFACE Recompute Phase 3 invariants without calling either solver.
% Input: an archived run folder. Output: one row per experiment, no writes.
root=fileparts(mfilename('fullpath'));
original=path; restore=onCleanup(@()path(original));
addpath(fullfile(root,'src','hydrology'));
file=@(name)fullfile(src,name);
meta=jsondecode(fileread(file('run.json')));
parent=fullfile(root,'reports','phase2',meta.parent);
rain=jsondecode(fileread(fullfile(parent,'run.json')));
check={file('surface.mat'),meta.dataHash;file('surface.json'),meta.configHash;...
    file('kirstetter.csv'),meta.flumeHash;fullfile(parent,'rain.mat'),meta.rainHash;...
    fullfile(root,'reports','phase1',rain.parent,'city.mat'),meta.cityHash};
for k=1:size(check,1)
    assert(strcmp(shaRain(check{k,1}),check{k,2}),'Mismatch in %s',check{k,1});
end
b=load(file('surface.mat'),'city','focus');
t=b.city.terrain; A=t.dx*t.dy;
S=readtable(file('summary.csv'),'TextType','string');
assert(height(S)==10 && numel(unique(S.caseID))==10);
audit=table;
for k=1:height(S)
    id=S.caseID(k);
    data=load(file(id+".mat"),'s'); s=data.s; c=s.cfg;
    L=readtable(file(id+"_ledger.csv"));
    assert(isequal(L.Properties.VariableNames,s.ledger.Properties.VariableNames));
    assert(all(abs(L{:,:}-s.ledger{:,:})<=1e-11*(1+abs(L{:,:})),'all'));
    assert(L.time_s(1)==0 && L.dt_s(1)==0 && L.time_s(end)==c.end_s && ...
        all(diff(L.time_s)==L.dt_s(2:end)) && all(L.dt_s(2:end)>0));
    assert(all(L.CFL<=c.cflLimit) && all(L.min_m>=0) && all(s.frames>=0,'all'));
    assert(~any(L{:,{'initial_m3','external_m3','drain_m3','overflow_m3','correction_m3'}},'all'));
    V=cumsum(L.dt_s.*[L.rain_m3ps L.inf_m3ps L.out_m3ps]);
    assert(max(abs(V-[L.rain_m3 L.inf_m3 L.out_m3]),[],'all')<c.absTol_m3);
    mass=max(abs(V(:,1)-V(:,2)-V(:,3)-L.storage_m3));
    assert(mass<c.absTol_m3 && abs(V(end,1)-30000)<c.absTol_m3);
    [ok,idx]=ismember(s.frameTimes,L.time_s); assert(all(ok));
    F=reshape(s.frames,[],numel(idx));
    stored=max(abs(A*sum(F,1)'-L.storage_m3(idx)));
    assert(stored<c.absTol_m3 && all(A*sum(F>c.threshold_m,1)'==L.area_m2(idx)));
    assert(~any(F(t.buildingMask(:),:),'all') && all(s.peak>=max(s.frames,[],3),'all'));
    areaTime=A*sum(s.duration_s,'all');
    mismatch=abs(areaTime-sum(L.dt_s.*L.area_m2)); assert(mismatch<1e-6);
    [peak,p]=max(L.max_m); [largest,q]=max(L.area_m2);
    assert(abs(max(s.peak,[],'all')-peak)<1e-12 && s.peakTime_s(L.peakCell(p))==L.time_s(p));
    % Independent reverse-head diagnostic using grid differences only.
    z=t.Z; z(t.buildingMask)=NaN; eta=z+s.frames(:,:,end);
    d1=-diff(eta,1,1).*sign(diff(z,1,1)); d2=-diff(eta,1,2).*sign(diff(z,1,2));
    d=[d1(:); d2(:)];
    assert(abs(max([0;d],[],'omitnan')-S.reverseHead_m(k))<1e-10 && nnz(d>c.wet_m)==S.reverseEdges(k));
    observed=[V(end,:) L.storage_m3(end) peak L.time_s(p) largest L.time_s(q)];
    expected=S{k,{'rain_m3','inf_m3','out_m3','end_m3','peak_m','peak_s','maxArea_m2','maxArea_s'}};
    assert(max(abs(observed-expected))<1e-7);
    if id=="S04", assert(isequaln(s,b.focus)); end
    audit=[audit; table(id,height(L)-1,numel(idx),mass,stored,areaTime,mismatch,...
        'VariableNames',{'caseID','steps','frames','maxBalance_m3','maxStorageDiff_m3',...
        'areaTime_m2s','areaTimeDiff_m2s'})]; %#ok<AGROW>
end
legacy=fullfile(root,'reports','phase3','H03_20261217_195158_417','S04_ledger.csv');
assert(strcmp(shaRain(legacy),shaRain(file('downhill_ledger.csv'))),'Original model regression failed.');
F=readtable(file('flume.csv'),'TextType','string');
for label=["Manning","Composite"]
    G=F(F.effective==0 & F.model==label,:);
    assert(height(G)==3 && all(abs(G.error_s-(G.model10_s-G.obs10_s))<1e-10));
    fprintf('%s nominal timing MAE = %.6f s\n',label,mean(abs(G.model10_s-G.obs10_s)));
end
fprintf('Verified %d cases, %d accepted steps, %d saved fields and original ledger.\n',...
    height(audit),sum(audit.steps),sum(audit.frames));
end
