function B=studyInputs(root)
%STUDYINPUTS Read only necessary fields for -nojvm batch; check hashes externally.
read=@(s)jsondecode(fileread(fullfile(root,'config',s+".json")));
B.person=read("people");B.d=read("drain");B.c=read("surface");w=read("wave");
for name=["slopeFloor","solveTol_m","explicitEdge"],B.c.(name)=w.(name);end
B.roads=read("road");B.rain=read("rain");B.opt=read("route");B.opt.ctrl=read("mpc");
q=load(fullfile(root,'reports','phase6',B.person.parent,'road.mat'),'R');
B.city=q.R.city;B.reference=q.R;
B.m=waveMesh(B.city.terrain,B.c);B.g=drainGraph(B.city,B.d,B.c);
B.person.fit=walkBench(fullfile(root,'data','people','walk.csv'),B.person);assert(B.person.fit.passed);
B.P=spawnPeople(q.R,B.person);r=B.city.roads;M=height(r);
W=sparse([r.fromNode;r.toNode],repmat((1:M)',2,1),1,height(B.city.nodes),M);
B.weights=full(W)./max(1,full(sum(W,2)));
end
