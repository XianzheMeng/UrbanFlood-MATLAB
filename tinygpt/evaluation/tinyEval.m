function r=tinyEval(P,D,ids,c)
%TINYEVAL Exact token-weighted means, including one EOS per document.
n=0;h=0;ok=0;
for i=1:16:numel(ids)
    [X,Y]=tinyBatch(D,ids(i:min(i+15,end)));
    [value,~,d]=tinyNet(P,X,Y,c,false);h=h+d.n*value;n=n+d.n;ok=ok+d.correct;
end
r=[h/n exp(h/n) ok/n n];
end
