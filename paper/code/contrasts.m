function contrasts(d)
% Paired effects. The archive and the new arms use the same demographic RNG.
a=readtable(fullfile(d,'paired.csv'),'TextType','string');
p=sortrows(a(a.arm=="mpc",:),'seed'); f=sortrows(a(a.arm=="fixed",:),'seed');
assert(isequal(p.seed,(24108:24137)',f.seed));
X=table;Y=table(p.seed,'VariableNames',{'seed'});
for j=[2 12]
    b=readtable(fullfile(d,"pairs"+j+".csv"));b=sortrows(b(b.seed~=24107,:),'seed');
    assert(isequal(b.seed,p.seed)&&all(b.population==10925));
    M=[p.unresolved p.risk_pp p.total_person_min/10925 p.waiting_min];
    B=[b.unresolved b.risk_pp b.restricted_min b.queue_person_min];
    if j==2,D=M-B;tag="moving_uniform";else,D=B-M;tag="off_base";end
    fields=["unfinished" "exposure" "restricted" "waiting"];
    for k=1:4
        x=D(:,k);Y.(tag+"_"+fields(k))=x;
        n=numel(x);mu=mean(x);s=std(x);h=2.045229642*s/sqrt(n);
        row=table(tag,fields(k),n,mu,s,median(x),min(x),max(x),mu-h,mu+h,nnz(x>0),nnz(x<0),...
            'VariableNames',{'contrast','outcome','n','mean','sd','median','min','max','lo','hi','positive','negative'});
        X=[X;row]; %#ok<AGROW>
    end
end
Y.extra=p.unresolved-f.unresolved;
Y.time=p.total_person_min-f.total_person_min;
Y.exposure=p.risk_pp-f.risk_pp;
Y.lambda=-Y.time./Y.extra;
writetable(X,fullfile(d,'effects.csv'));writetable(Y,fullfile(d,'differences.csv'));
disp([-mean(Y.time)/mean(Y.extra) min(Y.lambda) median(Y.lambda) max(Y.lambda)])
end
