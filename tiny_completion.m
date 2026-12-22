function B=tiny_completion(out)
%TINY_COMPLETION Post-hoc length sensitivity. Preserve all original samples.
root=fileparts(mfilename('fullpath'));old=path;restore=onCleanup(@()path(old));addpath(genpath(fullfile(root,'tinygpt')));
a=load(fullfile(out,'d64_s25111','final.mat'));D=tinyCorpus(a.c);
T=readtable(fullfile(out,'samples.csv'),'Encoding','UTF-8','TextType','string');
T=T(T.stage=="trained",:);T.long=strings(height(T),1);T.longStop=T.long;
T.exact=false(height(T),1);T.trainMatch=T.exact;T.extendedLength=zeros(height(T),1);
for i=1:height(T)
    [text,~,reason]=tinyGenerate(a.P,D,a.c,T.prompt(i),T.temp(i),T.seed(i),64);
    assert(startsWith(text,T.text(i)));T.long(i)=text;T.longStop(i)=reason;
    T.extendedLength(i)=strlength(text);match=D.raw.text==T.prompt(i)+text;
    T.exact(i)=any(match);T.trainMatch(i)=any(match&D.raw.split=="train");
end
B=table;
for temp=a.c.temperatures(:)'
    q=T(T.temp==temp,:);
    B=[B;table(temp,height(q),nnz(q.stop=="EOS"),nnz(q.longStop=="EOS"),nnz(q.exact),nnz(q.trainMatch),...
        'VariableNames',{'temperature','samples','EOS36','EOS64','exact','trainMatch'})]; %#ok<AGROW>
end
writetable(T,fullfile(out,'extended_samples.csv'),'Encoding','UTF-8');writetable(B,fullfile(out,'completion.csv'));disp(B);
end
