function D=decisionInputs(root,k)
%DECISIONINPUTS Verify all coupled archives before releasing any fields.
cfg=jsondecode(fileread(fullfile(root,'config','decision.json')));
if nargin<2,k=cfg.frame;end
validateattributes(k,{'double'},{'scalar','integer','>=',1,'<=',120});
src=fullfile(root,'reports','phase9',cfg.parent);
main=fullfile(src,'main.mat');assert(strcmp(shaRain(main),cfg.mainHash),'Decision:Parent','Changed main run');
D=load(main,'L','Z','c','o');[D.R,c]=peopleInputs(root);
assert(strcmp(c.parentHash,D.c.parentHash)&&D.c.step_s==10 && D.o.ctrl.horizon_min==10);
base=fullfile(root,'reports','phase5',D.R.cfg.parent,'base.mat');
assert(strcmp(shaRain(base),D.R.cfg.baseHash));
a=load(base,'z');D.z=a.z;D.cfg=cfg;D.k=k;D.j=1+(k-1)*6;
assert(D.z.frameTimes(k)==D.Z.time_s(D.j)&&D.R.time_s(k)==D.Z.time_s(D.j));
assert(height(D.R.roads)==42&&height(D.R.city.shelters)==4&&size(D.z.nodeFrames,2)==26);
D.version=string(cfg.mainHash)+"-k"+k+"-v"+cfg.release;
D.base=decisionSolve(D,100);M=D.L.mpc;
assert(isequal(D.base.valid(k,:),M.valid(k,:))&&isequal(D.base.candidateEdge(:,:,k),M.candidateEdge(:,:,k))...
    &&isequal(D.base.candidateNext(:,:,k),M.candidateNext(:,:,k))&&isequaln(D.base.metrics(k,:,:),M.metrics(k,:,:))...
    &&isequal(D.base.objective(k,:),M.objective(k,:))&&isequal(D.base.arrivals(k,:),M.arrivals(k,:)));
end
