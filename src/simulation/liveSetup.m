function B=liveSetup(root)
%LIVESETUP Read verified geometry and constant coefficients. No future fields.
[city,~,B.c,B.d]=drainInputs(root);
[R,B.person]=peopleInputs(root);
B.city=city;B.m=waveMesh(city.terrain,B.c);B.g=drainGraph(city,B.d,B.c);
r=R.roads;M=height(r);
W=sparse([r.fromNode;r.toNode],repmat((1:M)',2,1),1,height(city.nodes),M);
B.weights=full(W)./max(1,full(sum(W,2)));
B.roads=R.cfg;B.P=spawnPeople(R,B.person);
read=@(f)jsondecode(fileread(fullfile(root,'config',f+".json")));
B.rain=read("rain");B.opt=read("route");B.opt.ctrl=read("mpc");
B.cfg=read("app");B.decision=read("decision");
assert(B.person.step_s==10&&B.c.frame_s==60&&B.c.end_s==7200&&B.person.seed==B.cfg.seed);
end

