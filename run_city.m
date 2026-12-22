function out=run_city()
%RUN_CITY Rebuild Phase 1 from the locked synthetic configuration and run tests.
% Returns a new evidence directory. No changes to the Phase 0 baseline.
clock=tic; root=fileparts(mfilename('fullpath'));
saved=path; cleanup=onCleanup(@()path(saved));
addpath(fullfile(root,'src','city'),fullfile(root,'src','visualization'));
id=['C01_' char(datetime('now','Format','yyyyMMdd_HHmmss_SSS'))];
out=fullfile(root,'reports','phase1',id);
[ok,msg,tag]=mkdir(out); assert(ok && isempty(tag),'City:Output','Cannot create new run: %s',msg);
file=fullfile(root,'config','city.json');
copyfile(file,out);
cfg=jsondecode(fileread(file));
assert(isequal(cfg.extent_m(:),[1000;1000]) && isequal(cfg.step_m(:),[10;10]) && ...
    isempty(cfg.terrainFile),'City:Preset','For other extents or imported terrain call cityModel directly.');
r=runtests(fullfile(root,'tests','unit','testCity.m'));
results=table(string({r.Name})',[r.Passed]',[r.Failed]',[r.Incomplete]',[r.Duration]',...
    'VariableNames',{'test','pass','fail','incomplete','duration_s'});
writetable(results,fullfile(out,'tests.csv')); assertSuccess(r);
s=cityModel(cfg); u=s.terrain; B=s.buildings;
save(fullfile(out,'city.mat'),'s','-v7');
meta=struct('run',id,'version',version,'seed',cfg.seed,'configHash',digest(file),...
    'dataHash',digest(fullfile(out,'city.mat')),'path',['reports/phase1/' id],...
    'generated',char(datetime('now','TimeZone','local','Format',"yyyy-MM-dd'T'HH:mm:ssXXX")));
for f=["nodes","roads","buildings","drains","pipes","shelters"]
    data=s.(f);
    if f=="roads", data.gridCells=[]; end
    writetable(data,fullfile(out,f+".csv"));
end
[i,j]=find(s.cellToRoad);
writetable(table(i,j,'VariableNames',{'cellID','edgeID'}),fullfile(out,'road_cells.csv'));
writematrix(u.Z,fullfile(out,'Z_south_first_m.csv'));
writematrix(u.fill_m,fullfile(out,'fill_m.csv'));
writetable(s.service.previous.cut,fullfile(out,'lower_cut.csv'));
writetable(array2table([B.ID B.persons s.distance_m s.service.assignment B.unassigned],...
    'VariableNames',{'building','demand','D1_m','D2_m','D3_m','D4_m','S1','S2','S3','S4','unassigned'}),...
    fullfile(out,'assignment.csv'));
area=accumarray(u.landUse(:),u.dx*u.dy);
land=table((1:4)',["grass";"soil";"asphalt";"roof"],area,100*area/sum(area),cfg.roughness,cfg.infiltration_mmph,...
    'VariableNames',{'code','class','area_m2','percent','Manning_n','infiltration_mmph'});
writetable(land,fullfile(out,'land.csv'));
disp(land); disp(s.shelters);
[low,a]=min(u.Z,[],'all'); [high,b]=max(u.Z,[],'all');
[X,Y]=meshgrid(u.xCenters,u.yCenters);
stats=table(low,X(a),Y(a),high,X(b),Y(b),mean(u.Z,'all'),u.fillVolume_m3,max(u.fill_m,[],'all'),...
    nnz(u.fill_m>0)*u.dx*u.dy,sum(B.persons),s.service.radius_m,s.service.previous.radius_m,s.service.previous.flow,...
    'VariableNames',{'min_m','xMin','yMin','max_m','xMax','yMax','mean_m','fill_m3','maxFill_m','filled_m2',...
    'persons','radius_m','lower_m','lowerPersons'});
writetable(stats,fullfile(out,'stats.csv')); disp(stats);
% A grid check with identical continuous surface and outlet abscissa.
steps=[20;10;5]; gridCheck=zeros(3,4);
for k=1:3
    tmp=cfg; tmp.step_m=[1;1]*steps(k); g=terrainGrid(tmp);
    gridCheck(k,:)=[steps(k) g.fillVolume_m3 max(g.fill_m,[],'all') g.Z(g.outlet)];
end
writetable(array2table(gridCheck,'VariableNames',{'step_m','fill_m3','maxFill_m','outletZ_m'}),fullfile(out,'resolution.csv'));
% Controlled change of capacity distribution without changing total supply.
shift=[0;500;1000;1500;2000;2500]; study=zeros(numel(shift),5);
for k=1:numel(shift)
    cap=s.shelters.capacity+[1;-1;0;0]*shift(k);
    sol=serviceRadius(s.distance_m,B.persons,cap);
    study(k,:)=[shift(k) cap(1) cap(2) sol.radius_m sol.previous.flow];
end
writetable(array2table(study,'VariableNames',{'shift_S2_to_S1','S1','S2','radius_m','previousFlow'}),fullfile(out,'sensitivity.csv'));
% Identify the geographically unreachable sources at the previous threshold.
min_m=min(s.distance_m,[],2);
blocked=min_m>s.service.previous.radius_m;
writetable(table(B.ID(blocked),B.persons(blocked),min_m(blocked),...
    'VariableNames',{'building','persons','nearest_m'}),fullfile(out,'blindspots_lower.csv'));
meta.nTests=numel(r);
meta.compute_s=toc(clock);
writelines(string(jsonencode(meta,'PrettyPrint',true)),fullfile(out,'run.json'));
drawCity(out,out);
meta.total_s=toc(clock);
writelines(string(jsonencode(meta,'PrettyPrint',true)),fullfile(out,'run.json'));
fprintf('PASS %d/%d. Output %s\n',sum(results.pass),height(results),out);
end

function hash=digest(file)
fid=fopen(file,'rb'); assert(fid>=0);
cleanup=onCleanup(@()fclose(fid));
md=java.security.MessageDigest.getInstance('SHA-256');
md.update(fread(fid,Inf,'*int8'));
hash=lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
