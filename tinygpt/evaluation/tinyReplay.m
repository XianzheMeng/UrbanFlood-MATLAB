function z=tinyReplay(p,D,mode)
%TINYREPLAY Full training replay or checkpoint-to-end continuation.
a=load(fullfile(p,'final.mat'));c=a.c;O=a.order;
if mode=="full"
    P=tinyInit(c,D.V,a.d,a.seed);A=[];first=1;assert(isequal(P,a.initial));
else
    q=load(fullfile(p,'mid.mat'));P=q.P;A=q.A;first=q.step+1;
    assert(isequal(q.order,O)&&isequal(q.c,c)&&q.step==A.t);
end
R=readtable(fullfile(p,'steps.csv'));delta=0;
for i=first:size(O,2)
    [X,Y]=tinyBatch(D,O(:,i));[P,A,line]=tinyStep(P,A,X,Y,c,size(O,2));
    delta=max(delta,abs(line(2)-R.loss(i)));
end
gap=0;
for key=string(fieldnames(P))'
    gap=max(gap,max(abs(P.(key)-a.P.(key)),[],'all'));
end
z=table(mode,first,A.t,delta,gap,'VariableNames',{'mode','first','last','maxLossError','maxWeightError'});
assert(max(delta,gap)<c.repeatTolerance,'Tiny:Replay','Replay mismatch.');
end
