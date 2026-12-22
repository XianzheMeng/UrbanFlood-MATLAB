function r = serviceRadius(D,p,c)
%SERVICERADIUS Exact bottleneck assignment (m, persons). Inf = unreachable.
% Returns integer assignment and cut for the preceding distance threshold.
p=p(:); c=c(:);
assert(isequal(size(D),[numel(p) numel(c)]) && all(D(:)>=0) && ...
    all(isfinite([p;c]) & [p;c]>=0 & [p;c]==floor([p;c])),'City:Input','Invalid data.');
N=sum(p); d=unique(D(isfinite(D)));
if N==0
    r=solveAt(D,p,c,0); r.previous=r; return
end
lo=0; hi=numel(d)+1;
while hi>lo+1
    mid=floor((lo+hi)/2);
    test=solveAt(D,p,c,d(mid));
    if test.flow==N, hi=mid; else, lo=mid; end
end
levels=[-Inf;d;Inf];
r=solveAt(D,p,c,levels(hi+1));
r.previous=solveAt(D,p,c,levels(lo+1));
assert(r.previous.flow<N && (isinf(r.radius_m) || r.flow==N),'City:Radius','Bad bracket.');
end

function s=solveAt(D,p,c,limit)
[m,n]=size(D); sink=m+n+2;
[i,j]=find(isfinite(D) & D<=limit);
a=[ones(m,1);1+i;1+m+(1:n)'];
b=[1+(1:m)';1+m+j;repmat(sink,n,1)];
w=[p;sum(p)*ones(size(i));c];
G=digraph(a,b,w,sink);
[f,F,left]=maxflow(G,1,sink);
X=full(adjacency(F,'weighted'));
X=X(2:m+1,m+2:end-1);
take=ismember(a,left) & ~ismember(b,left);
cut=table(a(take),b(take),w(take),'VariableNames',{'from','to','persons'});
assert(sum(cut.persons)==f && sum(X,'all')==f && all(sum(X,2)<=p) && ...
    all(sum(X,1)'<=c) && all(X(:)==floor(X(:)) & X(:)>=0) && ...
    all(X(~isfinite(D) | D>limit)==0),'City:Certificate','Invalid flow or cut.');
s=struct('radius_m',limit,'flow',f,'assignment',X,'cut',cut,'left',left);
end
