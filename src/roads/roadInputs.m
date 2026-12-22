function [city,c,h,z,ref]=roadInputs(root)
%ROADINPUTS Match the coupled run to its city, uncoupled control and time base.
c=jsondecode(fileread(fullfile(root,'config','road.json')));
p=fullfile(root,'reports','phase5',c.parent);
meta=jsondecode(fileread(fullfile(p,'run.json')));
assert(strcmp(meta.run,c.parent) && meta.seed==c.seed && ...
    strcmp(shaRain(fullfile(p,'drain.mat')),meta.dataHash) && ...
    strcmp(shaRain(fullfile(p,'base.mat')),c.baseHash),'Road:Parent','Changed parent.');
a=load(fullfile(p,'drain.mat'),'city','base');
b=load(fullfile(p,'base.mat'),'z');
city=a.city; ref=a.base; h=ref.cfg; z=b.z;
assert(isequal(z.frameTimes,ref.frameTimes,0:c.frame_s:h.end_s) && ...
    isequal(size(z.frames),size(ref.frames)) && all(isfinite(z.frames) & z.frames>=0,'all'));
assert(all(diff(c.depth_m)>0) && all(diff(c.speed_mps)>0) && ...
    all(c.releaseDepth_m<c.depth_m) && all(c.releaseSpeed_mps<[c.speed_mps(1);c.speed_mps]) && ...
    c.percentile>0 && c.percentile<=1 && c.minHold_s>=0,'Road:Limits','Invalid thresholds.');
for v={c.walkFactor,c.widthFactor}
    a=v{1};
    assert(numel(a)==4 && a(1)==1 && all(diff(a)<=0) && a(3)>0 && a(4)==0);
end
r=city.roads;
assert(height(r)==42 && all(r.capacity_persons_per_min>0) && all(r.freeSpeed_mps>0));
for e=1:height(r)
    assert(~isempty(r.gridCells{e}) && isequal(r.gridCells{e},find(city.cellToRoad(:,e))),...
        'Road:Map','Road %d disagrees with the reverse index.',e);
end
end
