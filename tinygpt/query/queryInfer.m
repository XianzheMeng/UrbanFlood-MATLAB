function [id,confidence,oov]=queryInfer(model,questions)
%QUERYINFER Score a one-character response over six permitted class codes.
q=strip(string(questions(:)));assert(all(strlength(q)>0 & strlength(q)<=60));
D=model.D;n=numel(q);id=zeros(n,1);confidence=id;oov=id;
for j=1:32:n
    idx=j:min(j+31,n);x=ones(max(strlength(q(idx)))+2,numel(idx));
    last=zeros(1,numel(idx));
    for k=1:numel(idx)
        seq=[D.bos tinyEncode(D,q(idx(k))) D.eos];
        oov(idx(k))=nnz(seq==D.unk);x(1:numel(seq),k)=seq;
        last(k)=numel(seq)+(k-1)*size(x,1);
    end
    [~,~,r]=tinyNet(model.P,x,[],model.c,false);
    logits=r.logits(model.codes,last);
    weights=exp(logits-max(logits,[],1));
    [confidence(idx),id(idx)]=max(weights./sum(weights,1),[],1);
end
end
