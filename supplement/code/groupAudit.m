function groupAudit
%GROUPAUDIT Partition both trajectories by the paired endpoint and blockage.
% Membership is defined after simulation; these strata are descriptive.
d=fullfile(fileparts(fileparts(mfilename('fullpath'))),'data');
rows=cell(30,1);
for j=1:30
    seed=24107+j;
    a=load(fullfile(d,sprintf('H2_250_%d.mat',seed)));
    b=load(fullfile(d,sprintf('H4_250_%d.mat',seed)));
    assert(isequal(a.P,b.P));
    ua=isfinite(a.Y.arrival);mb=isfinite(b.Y.arrival);
    D=(double(b.Y.bins)-double(a.Y.bins))/6;
    more=sum(D(:,5:6),2)>0;
    classes=[ua&mb,ua&~mb,~ua&mb,~ua&~mb,more,~more];
    assert(all(sum(classes,2)==2));
    rows{j}=[seed*ones(6,1) (1:6)' sum(classes)' double(classes)'*D ...
        double(classes)'*sum(D,2) double(classes)'*min(D(:,4),0) double(classes)'*max(D(:,4),0)];
    m=rows{j};assert(max(abs(sum(m(1:4,3:end))-sum(m(5:6,3:end))))<1e-6);
    assert(abs(sum(m(1:4,10))-(b.D.total-a.D.total))<1e-5);
end
T=array2table(vertcat(rows{:}),'VariableNames',{'seed','class','count','prepare','access','walk',...
    'queue','nodeBlock','edgeBlock','total','queueDecrease','queueIncrease'});
names=["bothArrive" "onlyUniformArrive" "onlyMovingArrive" "neitherArrive" "moreBlock" "sameOrLessBlock"];
T.group=reshape(names(T.class),[],1);writetable(T,fullfile(d,'groups_by_seed.csv'));
M=zeros(6,10);
for k=1:6,M(k,:)=mean(T{T.class==k,3:12},1);end
Q=array2table(M,'VariableNames',T.Properties.VariableNames(3:12));
Q.group=names';writetable(Q,fullfile(d,'groups.csv'));
end

