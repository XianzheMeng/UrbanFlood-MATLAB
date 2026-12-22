function front=paretoMPC(x,ok)
%PARETOMPC Both columns minimized. Exact ties remain nondominated.
front=logical(ok(:)) & all(isfinite(x),2); valid=front;
for i=find(valid)'
    front(i)=~any(valid & all(x<=x(i,:),2) & any(x<x(i,:),2));
end
% Independent sorted sweep, grouping ties in the first coordinate.
best=inf;check=false(size(valid));
for v=unique(x(valid,1))'
    group=valid & x(:,1)==v; low=min(x(group,2));
    if low<best,check(group & x(:,2)==low)=true;best=low;end
end
assert(isequal(check,front));
end
