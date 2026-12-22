function result=rainStudy(c,t)
%RAINSTUDY Fixed synthetic inputs and diagnostic checks for Phase 2.
% Output stores exact profiles, sampled curves, spatial maps and audit tables.
T=c.clock.duration_s; time=(0:c.clock.sample_s:T)';
assert(time(end)==T,'Rain:Clock','Duration not divisible by sample step.');
curves=table; steps=table; stats=table; snapshots=table; fields=cell(numel(c.scenarios),1);
A=t.dx*t.dy*numel(t.Z);
for k=1:numel(c.scenarios)
    a=c.scenarios(k); f=buildRain(a,c,t); p=f.p;
    fields{k}=f;
    assert(p.b(end)<=T,'Rain:Window','Scenario exceeds time window.');
    [r,d]=rainAt(p,time);
    q=integral(@(s)rainAt(p,s)/3600,p.a(1),p.b(end),'Waypoints',p.b(1:end-1),...
        'AbsTol',1e-12,'RelTol',1e-12);
    depth=rainGrid(f,0,T); vol=sum(depth,'all')*f.cell_m2/1000;
    assert(all(diff(d)>=-c.precision.depth_mm) && min(r)>=0 && ...
        max(abs([q-p.total_mm d(end)-q]))<c.precision.depth_mm && ...
        abs(vol-A*q/1000)<c.precision.volume_m3,'Rain:Audit','Non-conservative input.');
    id=string(a.id);
    curves=[curves;table(repmat(id,numel(time),1),time,time/60,r,d,...
        'VariableNames',{'id','time_s','time_min','intensity_mmph','depth_mm'})]; %#ok<AGROW>
    stats=[stats;table(id,string(a.description),a.seed,p.a(1),p.b(end),p.peak_mmph,...
        join(string(p.peak_s'/60),' / '),p.total_mm,q,vol,min(depth,[],'all'),max(depth,[],'all'),...
        'VariableNames',{'id','description','seed','start_s','end_s','peak_mmph','peakOnsets_min',...
        'total_mm','quadrature_mm','volume_m3','cellMin_mm','cellMax_mm'})]; %#ok<AGROW>
    for dt=c.clock.audit_s(:)'
        edges=unique([0:dt:T T]); lo=edges(1:end-1); hi=edges(2:end);
        exact=sum(rainDepth(p,lo,hi)); naive=sum(rainAt(p,lo).*(hi-lo)/3600);
        assert(abs(exact-q)<c.precision.depth_mm,'Rain:Split','Step dependence.');
        steps=[steps;table(id,dt,exact,exact-q,naive,naive-q,...
            'VariableNames',{'id','dt_s','integrated_mm','error_mm','left_mm','leftError_mm'})]; %#ok<AGROW>
    end
    if a.spatial
        times=c.spatial.snapshots_min; maps=zeros([f.shape numel(times)]);
        for j=1:numel(times)
            map=rainGrid(f,times(j)*60); maps(:,:,j)=map;
            [mx,index]=max(map,[],'all'); [iy,ix]=ind2sub(f.shape,index);
            x=f.x(ix); y=f.y(iy); if mx==0, x=NaN; y=NaN; end
            snapshots=[snapshots;table(times(j),mean(map,'all'),mx,x,y,...
                'VariableNames',{'min','mean_mmph','max_mmph','xMax_m','yMax_m'})]; %#ok<AGROW>
        end
        result.maps=maps; result.depth=depth; result.spatialIndex=k;
    end
end
% Temporal refinement of the moving field. The finest grid is a reference.
anchor=[120;60;30;15]; compare=zeros([size(t.Z) numel(anchor)]);
for k=1:numel(anchor)
    tmp=c; tmp.clock.anchor_s=anchor(k);
    trial=buildRain(c.scenarios(result.spatialIndex),tmp,t);
    compare(:,:,k)=rainGrid(trial,0,T);
end
delta=compare-compare(:,:,end);
rmse=reshape(sqrt(mean(delta.^2,[1 2])),[],1);
linf=reshape(max(abs(delta),[],[1 2]),[],1);
peak=reshape(max(compare,[],[1 2]),[],1);
result.refinement=table(anchor,rmse,linf,peak,'VariableNames',{'anchor_s','RMSE_mm','maxError_mm','maxDepth_mm'});
result.curves=curves; result.stats=stats; result.steps=steps;
result.fields=fields; result.snapshots=snapshots;
end
