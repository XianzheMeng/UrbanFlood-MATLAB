function [code,reason]=roadTimeline(t,D,V,c)
%ROADTIMELINE Time rows in seconds, edge columns. Age is measured since the last change.
t=t(:);
assert(isequal(size(D),size(V)) && size(D,1)==numel(t) && all(diff(t)>0));
names=string(c.states); code=ones(size(D)); reason=strings(size(D));
for i=1:size(D,2)
    changed=t(1); prior=names(1);
    for k=1:numel(t)
        [s,~,reason(k,i)]=stateStep(D(k,i),V(k,i),prior,t(k)-changed,c);
        if s~=prior, changed=t(k); end
        code(k,i)=find(names==s); prior=s;
    end
end
end
