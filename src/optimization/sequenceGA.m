function [G,D]=sequenceGA(J,a)
%SEQUENCEGA Retrospective label smoothing on FROZEN decision logs.
% A dynamic-programming optimum bounds every genetic search. No deployment.
[K,C]=size(J);cost=J(1,:);assert(all(any(isfinite(J),2)));
for k=2:K
    cost=J(k,:)+min(cost'+a.switchCost*(1-eye(C)),[],1);
end
lower=min(cost);pop=a.gaPopulation;seed=a.mainSeed+(1:a.gaRuns);
G=zeros(a.gaGen,a.gaRuns,2);D=zeros(a.gaRuns,K);
for j=1:a.gaRuns
    s=RandStream('mt19937ar','Seed',seed(j));
    pool=randi(s,C,pop,K);
    for g=1:a.gaGen
        p=sub2ind(size(J),repmat(1:K,pop,1),pool);bad=~isfinite(J(p));
        % Replace only invalid genes with the cheapest available at that tick.
        [~,best]=min(J,[],2); fix=repmat(best',pop,1);pool(bad)=fix(bad);
        p=sub2ind(size(J),repmat(1:K,pop,1),pool);
        f=sum(J(p),2)+a.switchCost*sum(diff(pool,1,2)~=0,2);
        assert(all(isfinite(f) & f>=lower-1e-8));
        [value,ix]=min(f);elite=pool(ix,:);G(g,j,:)=[value,mean(f)];
        % Binary tournaments, uniform crossover, independent mutation, elitism.
        i=randi(s,pop,2*pop,1);h=randi(s,pop,2*pop,1);b=f(h)<f(i);i(b)=h(b);
        pool1=pool(i(1:pop),:);pool2=pool(i(pop+1:end),:);take=rand(s,pop,K)<.5;
        pool1(take)=pool2(take);mut=rand(s,pop,K)<a.mutation;
        pool1(mut)=randi(s,C,nnz(mut),1);pool=pool1;pool(1,:)=elite;
    end
    D(j,:)=elite;
end
assert(all(diff(G(:,:,1),1,1)<=1e-9,'all'));
G=struct('best',G(:,:,1),'mean',G(:,:,2),'optimum',lower,'seeds',seed);
end
