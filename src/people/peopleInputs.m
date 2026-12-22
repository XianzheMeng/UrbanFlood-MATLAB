function [R,c,bench]=peopleInputs(root)
%PEOPLEINPUTS Load one verified coupled road archive and check sources/shelters.
c=jsondecode(fileread(fullfile(root,'config','people.json')));
src=fullfile(root,'reports','phase6',c.parent);
assert(strcmp(shaRain(fullfile(src,'road.mat')),c.parentHash),'Agent:Parent','Road archive changed.');
D=load(fullfile(src,'road.mat'),'R'); R=D.R;
[fit,bench]=walkBench(fullfile(root,'data','people','walk.csv'),c);
assert(fit.passed,'Agent:Benchmark','Check mean error exceeds the configured tolerance.');
c.fit=fit;
B=R.city.buildings; S=R.city.shelters; X=R.city.service.assignment;
assert(all(sum(X,2)==B.persons) && all(sum(X,1)'<=S.capacity) && all(S.open) && all(S.occupied==0));
assert(all(X==fix(X) & X>=0,'all') && all(B.access_m>0));
% Verify both segments of the local access path against all OTHER footprints.
% Each synthetic building has an assumed door on the side facing its exit.
V=R.city.nodes;
for i=1:height(B)
    x=V.x_m(B.exitNode(i)); y=V.y_m(B.exitNode(i));
    across=B.south_m<B.y_m(i) & B.y_m(i)<B.south_m+B.height_m & ...
        B.west_m<max(x,B.x_m(i)) & B.west_m+B.width_m>min(x,B.x_m(i));
    along=B.west_m<x & x<B.west_m+B.width_m & ...
        B.south_m<max(y,B.y_m(i)) & B.south_m+B.height_m>min(y,B.y_m(i));
    assert(~any((across|along) & B.ID~=i),'Agent:Wall','Access crosses an unrelated building.');
    assert(abs(abs(x-B.x_m(i))+abs(y-B.y_m(i))-B.access_m(i))<1e-8);
end
end
