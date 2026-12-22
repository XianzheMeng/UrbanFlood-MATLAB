function [R,c,o,P,A]=routeInputs(root)
%ROUTEINPUTS Check sources and regenerate the same people before any reassignment.
o=jsondecode(fileread(fullfile(root,'config','route.json')));
[R,c]=peopleInputs(root);
src=fullfile(root,'reports','phase7',o.parent,'people.mat');
assert(strcmp(shaRain(src),o.hash) && o.seed==c.seed && o.guard_s>=0 && ...
    o.trendFrames>=1 && mod(o.forecast_s,60)==0 && o.riskWeight>=0 && o.queueWeight>=0);
A=load(src,'dynamic','fixed','c'); P=spawnPeople(R,c);
assert(isequaln(A.c,c) && isequaln(P,A.dynamic.P(:,1:9),A.fixed.P(:,1:9)));
end
