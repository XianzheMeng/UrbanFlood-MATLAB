function r=tinyBigram(D,ids)
%TINYBIGRAM Fit add-one transition counts only on training documents.
[x,y]=tinyBatch(D,D.train);keep=y~=1;
M=accumarray([x(keep),y(keep)],1,[D.V D.V])+1;M=M./sum(M,2);
[x,y]=tinyBatch(D,ids);keep=y~=1;x=x(keep);y=y(keep);
h=-mean(log(M(sub2ind(size(M),x,y))));[~,pred]=max(M,[],2);
r=[h exp(h) mean(pred(x)==y) numel(y)];
end
