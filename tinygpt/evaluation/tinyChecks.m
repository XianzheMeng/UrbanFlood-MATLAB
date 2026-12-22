function T=tinyChecks(c,D)
%TINYCHECKS Fail before training on any leakage, mask or calculus defect.
T=tinyGradCheck(c);
assert(isempty(intersect(D.raw.event(D.train),D.raw.event(D.validation))));
assert(isempty(intersect(D.raw.event(D.test),D.raw.event([D.train;D.validation]))));
assert(isequal(D.vocab,unique(char(join(D.raw.text(D.train),"")),'sorted')));
P=tinyInit(c,D.V,16,91);X=[2 2;5 5;6 6;8 9;9 8];Y=[5 5;6 6;8 9;9 8;3 3];
[l,~,a]=tinyNet(P,X,Y,c,true);A=a.attention;
assert(all(A(repmat(triu(true(5),1),1,1,c.heads))==0));
assert(max(abs(sum(A,2)-1),[],'all')<1e-12);
assert(max(abs(a.logits(:,1:3)-a.logits(:,6:8)),[],'all')<1e-12);
assert(abs(l-tinyNet(P,[X;1 1],[Y;1 1],c,false))<1e-12);
assert(isequal(P,tinyInit(c,D.V,16,91)));
assert(~isequal(P,tinyInit(c,D.V,16,92)));
P.read(:)=0;assert(abs(tinyNet(P,X,Y,c,false)-log(D.V))<1e-12);
end
