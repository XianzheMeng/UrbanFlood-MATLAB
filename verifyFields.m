function T=verifyFields(out)
%VERIFYFIELDS Greedily decode only the numerical field on the held-out records.
% Reference text before the field is supplied, never the target digits.
root=fileparts(mfilename('fullpath'));old=path;restore=onCleanup(@()path(old));
addpath(genpath(fullfile(root,'tinygpt')));if nargin==0,out=tempname;end
assert(~isfolder(out));mkdir(out);disp(out);
base=fullfile(root,'reports','phase11','T11_20261218_161450_840');
a=load(fullfile(base,'d64_s25111','final.mat'));D=tinyCorpus(a.c);
T=D.raw(D.raw.split=="test"&D.raw.topic<4,:);T.prefix=strings(height(T),1);
T.target=T.prefix;T.free=T.prefix;T.forced=T.prefix;T.pure=T.prefix;
symbols=["积水深度为","管网蓄水量为","累计到达避难点"];width=[2 3 3];digits=tinyEncode(D,'0123456789');
for i=1:height(T)
    j=T.topic(i);stem=extractBefore(T.text(i),symbols(j))+symbols(j);
    T.prefix(i)=stem;T.target(i)=extractBetween(T.text(i),strlength(stem)+1,strlength(stem)+width(j));
    seq=[D.bos tinyEncode(D,stem)];assert(~any(seq==D.unk));f=seq;u=seq;g=seq;
    for k=1:width(j)
        [~,~,z]=tinyNet(a.P,f(:),[],a.c,false);[~,best]=max(z.logits(digits,end));f(end+1)=digits(best);
        [~,~,z]=tinyNet(a.P,u(:),[],a.c,false);[~,best]=max(z.logits(digits,end));
        T.forced(i)=T.forced(i)+string(best-1);u(end+1)=tinyEncode(D,extractBetween(T.target(i),k,k));
        [~,~,z]=tinyNet(a.P,g(:),[],a.c,false);[~,best]=max(z.logits(:,end));g(end+1)=best;
        if best>4,T.pure(i)=T.pure(i)+string(D.vocab(best-4));else,T.pure(i)=T.pure(i)+"*";end
    end
    T.free(i)=string(D.vocab(f(numel(seq)+1:end)-4));
end
T.absError=abs(str2double(T.target)-str2double(T.free));
for j=1:3
    m=T.topic==j;assert(nnz(m)==16);
    fprintf('topic %d forced %d free %d fullVocab %d MAE %.3f\n',j,nnz(T.forced(m)==T.target(m)),...
        nnz(T.free(m)==T.target(m)),nnz(T.pure(m)==T.target(m)),mean(T.absError(m)))
end
writetable(T,fullfile(out,'numbers.csv'),'Encoding','UTF-8');
end
