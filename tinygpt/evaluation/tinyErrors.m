function E=tinyErrors(P,D,c)
%TINYERRORS Token-level accuracy, separate numerical and nonnumerical targets.
[X,Y]=tinyBatch(D,D.test);[~,~,z]=tinyNet(P,X,Y,c,false);
[~,pred]=max(z.logits,[],1);y=Y(:)';digits=ismember(y,tinyEncode(D,'0123456789'));
E=table;
for group=["digit","other","EOS"]
    switch group
        case "digit",u=digits;
        case "other",u=~digits&y>4;
        case "EOS",u=y==3;
    end
    x=z.logits(:,u);x=x-max(x,[],1);trueY=y(u);
    h=mean(log(sum(exp(x),1))-x(trueY+D.V*(0:nnz(u)-1)));
    E=[E;table(group,nnz(u),mean(pred(u)==trueY),h,'VariableNames',{'class','tokens','accuracy','loss'})]; %#ok<AGROW>
end
end
