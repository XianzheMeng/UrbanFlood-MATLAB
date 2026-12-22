function [X,info]=beds(D,p,cap,mode)
%BEDS Integer transportation plan. Distances in m; absent arcs have Inf cost.
% First maximize people served, then minimize total person-metres.
p=p(:); cap=cap(:); [m,n]=size(D); F=sum(p); X=zeros(m,n);
assert(numel(p)==m && numel(cap)==n && all(D>=0,'all') && ...
    all([p;cap]>=0 & isfinite([p;cap]) & fix([p;cap])==[p;cap]),'Route:Demand','Bad input.');
info=struct('augmentations',0,'reducedMin',NaN,'dualGap',NaN);
if mode=="nearest" || mode=="greedy"
    % Nearest requests are not reservations. Greedy consumes remaining beds.
    [~,order]=sort(D,2);
    for i=1:m
        left=p(i);
        for j=order(i,:)
            if ~isfinite(D(i,j)),break;end
            if mode=="nearest", X(i,j)=left; break; end
            take=min(left,cap(j)-sum(X(:,j)));
            X(i,j)=take; left=left-take;
            if left==0,break;end
        end
    end
else
    assert(mode=="flow");
    % Residual reverse arcs let a later source displace earlier allocations.
    a=m+n+1; b=a+1; cost=inf(b); res=zeros(b);
    cost(a,1:m)=0; res(a,1:m)=p';
    cost(m+(1:n),b)=0; res(m+(1:n),b)=cap;
    cost(1:m,m+(1:n))=D; res(1:m,m+(1:n))=(F+1)*isfinite(D);
    rev=isfinite(cost'); tmp=-cost'; cost(rev)=tmp(rev);
    pot=zeros(1,b);
    while true
        d=inf(1,b); d(a)=0; pred=zeros(1,b); seen=false(1,b);
        for iter=1:b
            label=d; label(seen)=Inf; [best,i]=min(label);
            if ~isfinite(best),break;end
            seen(i)=true; j=find(res(i,:)>0 & ~seen);
            alt=best+cost(i,j)+pot(i)-pot(j); ok=alt<d(j);
            d(j(ok))=alt(ok); pred(j(ok))=i;
        end
        if ~isfinite(d(b)), break;end
        pot=pot+min(d,d(b));
        chain=b;
        while chain(1)~=a,chain=[pred(chain(1)) chain];end %#ok<AGROW>
        u=chain(1:end-1); v=chain(2:end);
        f=sub2ind(size(res),u,v); r=sub2ind(size(res),v,u);
        amount=min(res(f)); res(f)=res(f)-amount; res(r)=res(r)+amount;
        info.augmentations=info.augmentations+1;
    end
    X=res(m+(1:n),1:m)';
    rc=cost+pot'-pot;
    info.reducedMin=min([0;rc(res>0)]);
    assert(info.reducedMin>=-1e-7 && ~seen(b),'Route:Opt','Residual certificate failed.');
    % Dual for a prescribed total flow. Source/sink capacity multipliers
    % are nonpositive; interior forward arcs have no binding upper bound.
    dual=sum(X,'all')*(pot(b)-pot(a))+p'*min(0,pot(a)-pot(1:m))'+...
        cap'*min(0,pot(m+(1:n))-pot(b))';
    info.dualGap=sum(X(X>0).*D(X>0))-dual;
    assert(abs(info.dualGap)<1e-6,'Route:Dual','Nonzero optimality gap.');
end
info.missing=p-sum(X,2); info.overflow=max(0,sum(X,1)'-cap);
info.sum_m=sum(X(X>0).*D(X>0));
assert(all(info.missing>=0) && all(X(~isfinite(D))==0) && (mode=="nearest" || ~any(info.overflow)));
end
