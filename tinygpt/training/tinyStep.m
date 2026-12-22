function [P,A,logrow]=tinyStep(P,A,X,Y,c,steps)
%TINYSTEP Global clipping before moments. No decay on normalization vectors.
[loss,G]=tinyNet(P,X,Y,c,true);
keys=string(fieldnames(P))';sq=0;
if isempty(A)
    A=struct('t',0,'m',struct,'v',struct);
    for k=keys,A.m.(k)=zeros(size(P.(k)));A.v.(k)=A.m.(k);end
end
for k=keys,sq=sq+sum(G.(k).^2,'all');end
assert(isfinite(sq)&&isfinite(loss),'Tiny:Finite','Invalid loss or derivative.');
normG=sqrt(sq);scale=min(1,c.clip/max(normG,eps));A.t=A.t+1;t=A.t;
if t<=c.warmup
    lr=c.lr*t/c.warmup;
else
    lr=c.lr*(.1+.9*(1+cos(pi*(t-c.warmup)/(steps-c.warmup)))/2);
end
for k=keys
    g=scale*G.(k);A.m.(k)=c.beta1*A.m.(k)+(1-c.beta1)*g;
    A.v.(k)=c.beta2*A.v.(k)+(1-c.beta2)*g.^2;
    update=(A.m.(k)/(1-c.beta1^t))./(sqrt(A.v.(k)/(1-c.beta2^t))+c.epsilon);
    decay=c.weightDecay*~startsWith(k,["gain","shift"]);
    P.(k)=(1-lr*decay)*P.(k)-lr*update;
end
logrow=[t loss normG scale lr nnz(Y~=1)];
end
