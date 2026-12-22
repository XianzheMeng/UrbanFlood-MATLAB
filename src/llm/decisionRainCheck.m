function [T,B]=decisionRainCheck(root,cfg)
%DECISIONRAINCHECK Estimate a bounded linear/persistence blend on past data.
% No fitting on the evaluation day. This is a retrospective diagnostic.
src=fullfile(root,'reports','phase9',cfg.parent);
file=fullfile(src,'gauge_windows.csv');assert(strcmp(shaRain(file),cfg.windowsHash));
W=readtable(file);g=jsondecode(fileread(fullfile(src,'rain.json')));
[~,~,A]=gaugeAudit(fullfile(root,'data','rain_obs','utc72'),g.compare);
T=table;B=table;
for id=unique(W.station)'
    X=W(W.station==id,:);a=A(A.WBAN==id,:);
    [ok,j]=ismember(X.issue_min,a.end_min);assert(all(ok));
    assert(max(abs(X.observed-a.left_mmph(j+2)))<1e-9 && max(abs(X.hold-a.left_mmph(j)))<1e-9);
    assert(max(abs(X.linear-max(0,3*a.left_mmph(j)-2*a.left_mmph(j-1))))<1e-9);
    train=X.issue_min+10<=2880;test=X.issue_min>=2880;
    d=X.linear-X.hold;u=train & abs(d)>1e-12;
    assert(any(u));[r,ix]=sort((X.observed(u)-X.hold(u))./d(u));
    w=abs(d(u));alpha=min(1,max(0,r(find(cumsum(w(ix))>=sum(w)/2,1))));
    X.blend=X.hold+alpha*d;
    mae=@(x)mean(abs(x-X.observed(test)));
    T=[T;table(id,nnz(train),nnz(test),alpha,mae(X.hold(test)),mae(X.linear(test)),mae(X.blend(test)),...
        'VariableNames',{'station','training','testing','alpha','holdMAE','linearMAE','blendMAE'})]; %#ok<AGROW>
    B=[B;X(test,{'station','issue_min','observed','hold','linear','blend'})]; %#ok<AGROW>
end
end
