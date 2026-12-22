function [text,ids,stop]=tinyGenerate(P,D,c,prompt,temp,seed,limit)
%TINYGENERATE Sample unedited text with a reproducible local random stream.
validateattributes(temp,{'numeric'},{'scalar','real','positive','finite'});
prefix=[D.bos tinyEncode(D,prompt)];assert(numel(prefix)<=c.context);
s=RandStream('mt19937ar','Seed',seed);ids=[];stop="limit";
for i=1:limit
    [~,~,r]=tinyNet(P,prefix(:),[],c,false);z=r.logits(:,end)/temp;
    z([D.bos D.pad D.unk])=-Inf;w=exp(z-max(z));u=rand(s)*sum(w);
    next=find(cumsum(w)>u,1);if isempty(next),next=find(w>0,1,'last');end
    if next==D.eos,stop="EOS";break;end
    ids(end+1)=next;prefix(end+1)=next; %#ok<AGROW>
    if numel(prefix)>c.context,prefix=prefix(end-c.context+1:end);end
end
text=string(D.vocab(ids-4));if isempty(text),text="";end
end

