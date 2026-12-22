function reviewEvidence
%REVIEWEVIDENCE Independent checks for the additional chapters.
root=fileparts(mfilename('fullpath'));rep=fullfile(root,'reports');
read=@(name)readtable(fullfile(rep,name+".csv"),'TextType','string','Encoding','UTF-8');
a=read("phase1/C01_20261217_170419_265/assignment");
assert(isequal(a.building(sum(a{:,7:10}>0,2)>1)',[2 19 30 63]));
p=read("phase5/D05_20261218_082356_702/base_ledger");
on=find(diff([0;p.pumpOn])==1);off=find(diff([0;p.pumpOn])==-1);
assert(isequal((off-on)',[109 113 108 106 126 113])&&abs(sum(p.pump_m3)-1080)<1e-6);
g=read("phase3/H03_20261217_195727_903/S04_ledger");
assert(abs(g.out_m3(end)-1500.63253115696)<1e-6)
r=read("phase6/R06_20261218_093051_155/probe");assert(isequal([sum(r.in(1:42)),sum(r.in(43:60)),sum(r.out(1:42)),r.waitingEnd(end)],[990,585,432,527]))
t=read("phase7/A07_20261218_103155_998/paired");
assert(isequal([nnz(t.dynamic & t.fixed),nnz(~t.dynamic & t.fixed),nnz(t.dynamic & ~t.fixed),nnz(~t.dynamic & ~t.fixed)],[10705 102 61 57]))
assert(t.fixed_s(5017)==4230&&isnan(t.dynamic_s(5017)));
f=read("phase8/E08_20261218_112548_507/event_trials");assert(f.pending(1)==6920&&f.unserved(5)==1282);
s=read("phase9/M09_20261218_143221_262/revision");assert(all(s.FP+s.FN==s.wrongEdges));
z=read("phase9/M09_20261218_143221_262/summary");z=z(1:6,:);
for k=2:3
    V=[z.person_min z.risk_min z.unfinished];V=V(:,1:k);keep=true(6,1);
    for i=1:6,keep(i)=~any(all(V<=V(i,:),2)&any(V<V(i,:),2));end
    if k==2,assert(isequal(z.arm(keep),"window"));else,assert(isequal(z.arm(keep),["distance";"window"]));end
end
L=read("fields/numbers");assert(height(L)==48&&all(L.free==L.pure)&&all(L.target~=L.free&L.target~=L.forced));
assert(isequal(accumarray(L.topic,L.absError,[],@mean)',[21.5 258.125 254.375]))
Q=read("checked/audit");Q=Q(~ismember(Q.split,["train","validation"]),:);
assert(height(Q)==160&&nnz(Q.target<6)==110&&sum(Q.accept)==74&&all(Q.target(Q.accept>0)==Q.id(Q.accept>0)));
% Compare the restricted query with syntax alone on this same development set.
old=path;guard=onCleanup(@()path(old));addpath(genpath(fullfile(root,'tinygpt')));
grammar=false(height(Q),1);
for i=1:height(Q),grammar(i)=queryGuard(Q.question(i),1,1);end
assert(~any(grammar&Q.target==6));
fprintf('With syntax alone, %d prompts pass. With model, %d.\n',nnz(grammar),nnz(Q.accept))
R=read("checked/live");fields=["arrived" "awaitingEntry" "blocked" "closed" "rain_mmph"];
for i=1:5
    ix=R.test==i;assert(nnz(ix)==4&&all(R.answered(ix)==1&R.field(ix)==fields(i)&R.value(ix)==R.reference(ix)));
end
assert(all(R.answered(R.test>5)==0)&&height(R)==28)
fprintf('Evidence cross-checks passed.\n')
end
