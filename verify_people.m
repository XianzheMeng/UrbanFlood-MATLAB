function A=verify_people(out)
%VERIFY_PEOPLE Replay both archived policies without rerouting or simulation.
root=fileparts(mfilename('fullpath')); old=path; reset=onCleanup(@()path(old));
addpath(fullfile(root,'src','people'),fullfile(root,'src','hydrology'));
m=jsondecode(fileread(fullfile(out,'run.json')));
assert(strcmp(m.configHash,shaRain(fullfile(out,'people.json'))) && ...
    strcmp(m.benchHash,shaRain(fullfile(out,'walk.csv'))) && ...
    strcmp(m.peopleHash,shaRain(fullfile(out,'people.mat'))),'Agent:Archive','Data changed.');
d=load(fullfile(out,'people.mat')); c=d.c;
src=fullfile(root,'reports','phase6',c.parent,'road.mat');
assert(strcmp(shaRain(src),c.parentHash),'Agent:Parent','Road data changed.');
a=load(src,'R'); R=a.R;
assert(isequaln(d.fixed.P(:,1:9),d.dynamic.P(:,1:9),spawnPeople(R,c)));
A=[agentAudit(d.dynamic,R,c);agentAudit(d.fixed,R,c)];
assert(isequaln(d.summary(1:2,:),[agentStats(d.dynamic,c);agentStats(d.fixed,c)]));
C=d.dynamic.changes; key=C.node+(d.dynamic.P.destinationShelter(C.id)-1)*d.L.n;
assert(all(diff(C.time_s)>=0) && all(C.oldEdge~=C.newEdge) && ...
    all(C.newEdge==d.L.edge(sub2ind(size(d.L.edge),key,C.newPlan))) && ...
    all(C.oldEdge==d.L.edge(sub2ind(size(d.L.edge),key,C.oldPlan))));
fprintf('Verified %d person-steps, %d entries, %d state changes, %d decision changes.\n',...
    sum(A.personSteps),sum(A.entries),sum(A.stateChanges),height(C));
end
