function [loss,G,info]=tinyNet(P,X,Y,c,backward)
%TINYNET Causal decoder, dense matrix calculus, no automatic differentiation.
% X and Y are T-by-B. Y=1 denotes an ignored position. An empty target
% requests inference. Heads are pages, with no cross-sample attention.
[T,B]=size(X);[d,v]=size(P.token);H=c.heads;h=d/H;
assert(T<=c.context && mod(d,H)==0 && T>0 && B>0);
diagonal=isfield(c,'diagonal')&&c.diagonal;
mask=triu(true(T),1);if diagonal,mask=~eye(T);end
hidden=P.token(:,X(:))+repmat(P.pos(:,1:T),1,B);
cache=cell(c.layers,1);
for l=1:c.layers
    [a,n1]=normLayer(hidden,P,2*l-1);
    packed=P.("qkv"+l)*a;
    Q=toHeads(packed(1:d,:),h,H,T,B);K=toHeads(packed(d+1:2*d,:),h,H,T,B);
    V=toHeads(packed(2*d+1:end,:),h,H,T,B);
    S=pagemtimes(Q,'transpose',K,'none')/sqrt(h);
    S(repmat(mask,1,1,H*B))=-Inf;
    A=exp(S-max(S,[],2));A=A./sum(A,2);
    joined=fromHeads(pagemtimes(V,'none',A,'transpose'),h,H,T,B);
    res=hidden+P.("out"+l)*joined;
    [b,n2]=normLayer(res,P,2*l);
    z=P.("up"+l)*b;
    % Smooth GELU approximation and its exact local derivative.
    u=tanh(sqrt(2/pi)*(z+.044715*z.^3));f=.5*z.*(1+u);
    hidden=res+P.("down"+l)*f;
    if backward
        cache{l}=struct('a',a,'n1',n1,'Q',Q,'K',K,'V',V,'A',A,...
            'joined',joined,'b',b,'n2',n2,'z',z,'u',u,'f',f);
    end
end
[last,nf]=normLayer(hidden,P,2*c.layers+1);
logits=P.read*last;loss=NaN;G=struct;
if nargout>2
    info=struct('logits',logits,'attention',A(:,:,1:H),'mask',mask);
end
if isempty(Y),assert(~backward);return;end
assert(isequal(size(X),size(Y)));target=Y(:)';valid=target~=1;N=nnz(valid);assert(N>0);
idx=target+v*(0:T*B-1);score=logits-max(logits,[],1);e=exp(score);den=sum(e,1);
loss=sum(log(den(valid))-score(idx(valid)))/N;
if nargout>2
    [~,pred]=max(logits,[],1);info.correct=nnz(pred(valid)==target(valid));info.n=N;
end
if ~backward,return;end
D=e./den;D(idx)=D(idx)-1;D(:,~valid)=0;D=D/N;
G.read=D*last';[D,G]=normBack(P.read'*D,nf,P,G,2*c.layers+1);
for l=c.layers:-1:1
    r=cache{l};G.("down"+l)=D*r.f';
    df=.5*(1+r.u)+.5*r.z.*(1-r.u.^2).*sqrt(2/pi).*(1+3*.044715*r.z.^2);
    dz=(P.("down"+l)'*D).*df;G.("up"+l)=dz*r.b';
    [db,G]=normBack(P.("up"+l)'*dz,r.n2,P,G,2*l);D=D+db;
    G.("out"+l)=D*r.joined';dJ=toHeads(P.("out"+l)'*D,h,H,T,B);
    dV=pagemtimes(dJ,r.A);dA=pagemtimes(dJ,'transpose',r.V,'none');
    dS=r.A.*(dA-sum(r.A.*dA,2))/sqrt(h);
    dQ=pagemtimes(r.K,'none',dS,'transpose');dK=pagemtimes(r.Q,dS);
    stacked=[fromHeads(dQ,h,H,T,B);fromHeads(dK,h,H,T,B);fromHeads(dV,h,H,T,B)];
    G.("qkv"+l)=stacked*r.a';
    [da,G]=normBack(P.("qkv"+l)'*stacked,r.n1,P,G,2*l-1);D=D+da;
end
% Scatter-add contributions of repeated characters and repeated positions.
G.token=D*sparse(1:T*B,X(:)',ones(1,T*B),T*B,v);
G.pos=zeros(size(P.pos));G.pos(:,1:T)=sum(reshape(D,d,T,B),3);G=orderfields(G,P);
end
function x=toHeads(y,h,H,T,B)
x=reshape(permute(reshape(y,h,H,T,B),[1 3 2 4]),h,T,H*B);
end
function y=fromHeads(x,h,H,T,B)
y=reshape(permute(reshape(x,h,T,H,B),[1 3 2 4]),h*H,T*B);
end
function [v,n]=normLayer(x,P,i)
a=x-mean(x,1);n.inv=1./sqrt(mean(a.^2,1)+1e-5);n.z=a.*n.inv;
v=P.("gain"+i).*n.z+P.("shift"+i);
end
function [dx,G]=normBack(dy,n,P,G,i)
G.("gain"+i)=sum(dy.*n.z,2);G.("shift"+i)=sum(dy,2);
u=dy.*P.("gain"+i);dx=n.inv.*(u-mean(u,1)-n.z.*mean(n.z.*u,1));
end
