function tiny_evaluate(out)
%TINY_EVALUATE Held-out scoring, ablations, controlled latency and replay.
root=fileparts(mfilename('fullpath'));old=path;restore=onCleanup(@()path(old));addpath(genpath(fullfile(root,'tinygpt')));
a=load(fullfile(out,'data.mat'));D=a.D;R=readtable(fullfile(out,'training.csv'),'TextType','string');
c=jsondecode(fileread(fullfile(out,'tiny.json')));assert(height(R)==12&&isscalar(unique(R.tokens)));
primary="d"+c.primary+"_s"+c.seeds(1);p=fullfile(out,primary);main=load(fullfile(p,'final.mat'));
assert(maxNumCompThreads==1,'Tiny:Threads','Start MATLAB with -singleCompThread for timing and replay.');
T=tinySamples(main,D);writetable(T,fullfile(out,'samples.csv'),'Encoding','UTF-8');
writetable(tinyErrors(main.P,D,c),fullfile(out,'errors.csv'));
summary=table;
for stage=["initial","trained"]
    for temp=c.temperatures(:)'
        q=T(T.stage==stage&T.temp==temp,:);n=height(q);hits=0;matches=0;valid=0;
        for i=1:n
            text=q.text(i);assert(isequal(strtrim(join(string(tinyEncode(D,text))," ")),q.rawIDs(i))||text=="");
            m=regexp(char(text),'^([0-9]{3})号事件，','tokens','once');if isempty(m),continue;end
            hits=hits+1;id=str2double(m{1});if id<1||id>160,continue;end
            valid=valid+1;matches=matches+any(startsWith(D.raw.text(D.raw.event==id),q.prompt(i)+text));
        end
        summary=[summary;table(stage,temp,n,hits,valid,matches,numel(unique(q.text)),...
            'VariableNames',{'stage','temperature','n','format','validID','exactPrefix','distinct'})]; %#ok<AGROW>
    end
end
writetable(summary,fullfile(out,'generation.csv'));
[~,~,z]=tinyNet(main.P,D.X(1:14,D.validation(1)),[],c,false);
tokens=["始" string(cellstr(reshape(D.vocab(D.X(2:14,D.validation(1))-4),[],1)))'];
attention=z.attention;mask=z.mask;assert(isequal(size(attention),[14 14 4]));
save(fullfile(out,'attention.mat'),'tokens','attention','mask');
R.testLoss=zeros(height(R),1);R.testPPL=R.testLoss;R.testAcc=R.testLoss;R.inference_ms=R.testLoss;
L=zeros(height(R),c.timingRepeats);
for i=1:height(R)
    m=load(fullfile(out,R.id(i),'final.mat'));
    assert(isequal(m.order,a.order)&&isequal(m.vocab,D.vocab)&&isequal(m.initial,tinyInit(m.c,D.V,m.d,m.seed)));
    q=tinyEval(m.P,D,D.test,m.c);R.testLoss(i)=q(1);R.testPPL(i)=q(2);R.testAcc(i)=q(3);
    assert(abs(exp(R.testLoss(i))-R.testPPL(i))<1e-9 && R.testAcc(i)>0 && R.testAcc(i)<=1);
    v=tinyEval(m.P,D,D.validation,m.c);assert(abs(R.valAccuracy(i)-v(3))<1e-12);
    L(i,:)=tinyTime(m.P,D,m.c);R.inference_ms(i)=median(L(i,:));
end
writetable(R,fullfile(out,'metrics.csv'));writematrix(L,fullfile(out,'timings_ms.csv'));
base=[tinyEval(main.initial,D,D.test,c);tinyBigram(D,D.test);tinyEval(main.P,D,D.test,c)];
B=array2table(base,'VariableNames',{'loss','PPL','accuracy','tokens'});B.model=["initial";"bigram";"trained"];
writetable(B,fullfile(out,'baseline.csv'));disp(B);
replay=[tinyReplay(p,D,"full");tinyReplay(p,D,"resume")];disp(replay);writetable(replay,fullfile(out,'replay.csv'));
end

