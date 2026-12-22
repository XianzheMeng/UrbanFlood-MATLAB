function t=terrainGrid(c)
%TERRAINGRID Metric grid from analytic surface or documented local CSV/MAT DEM.
% Import convention: same extent, no resampling, cell centres, local coordinates.
L=c.extent_m; d=c.step_m; n=L./d;
assert(all(isfinite(n) & n>=2 & n==round(n)) && all(d>0),'City:Grid','Invalid grid.');
t.dx=d(1); t.dy=d(2);
t.xCenters=((1:n(1))-0.5)*d(1); t.yCenters=((1:n(2))-0.5)*d(2);
[X,Y]=meshgrid(t.xCenters,t.yCenters);
u=X/L(1); v=Y/L(2); h=c.channel;
if isempty(c.terrainFile)
    Z=c.datum_m+c.grade(1)*X+c.grade(2)*Y;
    for j=1:size(c.lobes,1)
        g=c.lobes(j,:);
        Z=Z+g(5)*exp(-0.5*(((u-g(1))/g(3)).^2+((v-g(2))/g(4)).^2));
    end
    Z=Z-h(4)*exp(-0.5*((u-h(1)-h(2)*sin(2*pi*v))/h(3)).^2);
else
    file=c.terrainFile; meta=jsondecode(fileread([file '.json']));
    assert(strcmp(meta.crs,'LOCAL_EN') && strcmp(meta.unit,'m') && ...
        isequal(meta.step_m(:),d(:)) && all(meta.origin_m(:)==0) && ...
        numel(meta.origin_m)==2 && ismember(string(meta.rowOrder),["SN","NS"]), ...
        'City:CRS','Require local metric grid with southwest origin.');
    [~,~,ext]=fileparts(file);
    switch lower(ext)
        case '.mat', a=load(file,'Z'); Z=double(a.Z);
        case '.csv', Z=readmatrix(file);
        otherwise, error('City:Format','Convert DEM to CSV or MAT before import.');
    end
    assert(isequal(size(Z),size(X)) && ~any(Z==meta.noData,'all'),'City:DEM','Size or NoData.');
    if strcmp(meta.rowOrder,'NS'), Z=flipud(Z); end
end
assert(isreal(Z) && all(isfinite(Z) & Z>=c.verticalRange_m(1) & ...
    Z<=c.verticalRange_m(2),'all'),'City:Elevation','Invalid elevation.');
t.Z=Z;
t.outlet=sub2ind(size(Z),1,min(n(1),1+floor(h(1)*n(1))));
[t.escape_m,t.parent]=spillTree(Z,t.outlet);
t.fill_m=t.escape_m-Z;
t.fillVolume_m3=sum(t.fill_m,'all')*prod(d);
end
