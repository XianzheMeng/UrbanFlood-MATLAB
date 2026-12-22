function order=tinyOrder(c,D)
%TINYORDER Same documents, order and target budget across all experiments.
s=RandStream('mt19937ar','Seed',c.orderSeed);n=numel(D.train);
assert(mod(n,c.batch)==0);order=zeros(c.batch,c.epochs*n/c.batch);
for e=1:c.epochs
    order(:,(e-1)*n/c.batch+(1:n/c.batch))=reshape(D.train(randperm(s,n)),c.batch,[]);
end
end
