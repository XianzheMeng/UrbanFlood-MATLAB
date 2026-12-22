function [model,results]=trainQuery(out)
%TRAINQUERY Fine-tune TinyGPT for snapshot field selection, with a matched control.
root=fileparts(mfilename('fullpath'));
if nargin==0,out=tempname;end
assert(~isfolder(out),'Use an unused directory to preserve previous runs.');mkdir(out);
old=path;guard=onCleanup(@()path(old));addpath(genpath(fullfile(root,'tinygpt')));
a=load(fullfile(root,'reports','phase11','T11_20261218_161450_840','d64_s25111','final.mat'));
[T,labels]=querySet();train=find(T.split=="train");c=a.c;
newChars=setdiff(unique(char(join(T.question(train),""))),a.vocab);
D=struct('vocab',[a.vocab newChars],'bos',2,'eos',3,'unk',4,'pad',1);
D.V=4+numel(D.vocab);D.train=train;codes=tinyEncode(D,'123456');
c.epochs=12;c.batch=12;c.lr=0.001;c.warmup=12;c.orderSeed=26201;
O=tinyOrder(c,D);N=size(O,2);X=ones(64,height(T));Y=X;
for i=train'
    seq=[D.bos tinyEncode(D,T.question(i)) D.eos];
    X(1:numel(seq),i)=seq;Y(numel(seq),i)=codes(T.target(i));
end
results=T;history=zeros(N,2);
for run=1:2
    P=tinyInit(c,D.V,64,26202);
    if run==1
        % Identical initialization on all added rows and columns.
        token=P.token;read=P.read;P=a.P;
        P.token=[P.token token(:,106:end)]; P.read=[P.read;read(106:end,:)];
    end
    A=[];
    for t=1:N
        idx=O(:,t);last=max(sum(X(:,idx)~=D.pad,1));xx=X(1:last,idx);yy=Y(1:last,idx);[P,A,line]=tinyStep(P,A,xx,yy,c,N);
        history(t,run)=line(2);
    end
    model=struct('P',P,'D',rmfield(D,'train'),'codes',codes,'c',c,'labels',labels);
    [id,score,oov]=queryInfer(model,T.question);
    if run==1
        save(fullfile(out,'query.mat'),'model');results.transfer=id;results.score=score;results.oov=oov;
    else
        results.scratch=id;results.scratchScore=score;
    end
end
save(fullfile(out,'control.mat'),'model');load(fullfile(out,'query.mat'),'model');
writetable(results,fullfile(out,'queries.csv'),'Encoding','UTF-8');
writematrix([(1:N)' history],fullfile(out,'loss.csv'));
for group=unique(T.split)'
    ix=T.split==group;fprintf('%s n=%d transfer=%d scratch=%d unknown=%d\n',group,nnz(ix),...
        nnz(results.transfer(ix)==T.target(ix)),nnz(results.scratch(ix)==T.target(ix)),nnz(results.oov(ix)>0));
end
end

