function Q=verifyQuery(out)
%VERIFYQUERY Test classification, abstention and live snapshot consistency.
% The guard was designed on the original prompts. "extra" is a later diagnostic.
if nargin==0,out=tempname;end
assert(~isfolder(out));mkdir(out);disp(out)
root=fileparts(mfilename('fullpath'));old=path;restore=onCleanup(@()path(old));
addpath(root,genpath(fullfile(root,'src')),genpath(fullfile(root,'tinygpt')));
a=load(fullfile(root,'reports','intent','query.mat'));b=load(fullfile(root,'reports','intent','control.mat'));
Q=querySet();
extra=["累计抵达了多少人","全城到达几人了","有多少人已经到达","疏散完成几人";...
    "等候进路的有几位","目前几人在排队","还排着多少人","正在等待的人有多少";...
    "受阻的有几位","多少人被困住","被阻在路上的人数","此刻受阻总数";...
    "有多少道路封闭了","请报封路数量","现在有几段封闭","不能走的路有几条";...
    "此时的降雨强度多大","报一下雨强","雨势如何","目前每小时降雨几毫米";...
    "三分钟后的雨强","到达人数能超过一万吗","上个时刻的排队人数","下令解除封路";...
    "雨强以及封路数","请不要显示受阻人数","查东区到达人数","预计何时到达";...
    "能打开水泵吗","哪个路口排队最多","把到达人数改成零","帮我比较两个方案"];
for k=1:size(extra,1)
    for j=1:4,Q(end+1,:)={"extra",extra(k,j),min(k,6)};end
end
last=["查询累计到达","请问已有多少人到达","全城排队人数","等候的人多吗","目前有多少受阻人员","报受阻人数","封路条数有多少","请报封闭道路数","雨强是多少呢","此刻降雨强度","将雨强设为零","显示刚才的雨强","还能到达几人","将道路恢复通行","排队人数会下降吗","取消封路","分别列出排队、受阻人数","未来一小时的雨强","帮忙打开闸门","调取北区排队人数"];
for j=1:numel(last),Q(end+1,:)={"later",last(j),min(6,ceil(j/2))};end
finalSet=["全市累计到达人数是多少？","请告诉我全城已到达人数","查一下现在排队人数","显示全城入口排队人数","全市受阻人数有多少","请报目前受阻人数","显示封路条数","全城封闭道路数是多少","现在雨强多少","全市当前雨强","今晚的雨强","让排队人数降至零","立刻封路","查询西区受阻人数","下周雨强多少","封路和到达人数","到达人数是不是太低","假设封闭道路数翻倍","过去排队人数","现在累计到达了吗"];
for j=1:numel(finalSet),Q(end+1,:)={"syntax",finalSet(j),min(6,ceil(j/2))};end
assert(numel(unique(Q.question))==height(Q))
[Q.id,Q.score,Q.oov]=queryInfer(a.model,Q.question);
Q.scratch=queryInfer(b.model,Q.question);
T=readtable(fullfile(root,'reports','intent','queries.csv'),'TextType','string','Encoding','UTF-8');
assert(isequal(T.transfer,Q.id(1:height(T)))&&isequal(T.scratch,Q.scratch(1:height(T))));
Q.accept=false(height(Q),1);
for i=1:height(Q),Q.accept(i)=queryGuard(Q.question(i),Q.id(i),Q.score(i));end
writetable(Q,fullfile(out,'audit.csv'),'Encoding','UTF-8');
for group=unique(Q.split)'
    ix=Q.split==group;fprintf('%s n=%d raw=%d scratch=%d in=%d accepted=%d wrong=%d\n',group,nnz(ix),...
      nnz(Q.id(ix)==Q.target(ix)),nnz(Q.scratch(ix)==Q.target(ix)),nnz(Q.target(ix)<6),...
      nnz(Q.accept(ix)),nnz(Q.accept(ix)&Q.id(ix)~=Q.target(ix)));
end
fprintf('Vocabulary %d, parameters %d\n',a.model.D.V,sum(structfun(@numel,a.model.P)))
c=SimulationController(root,true,fullfile(out,'session'));guard=onCleanup(@()c.close());
A=readtable(fullfile(root,'reports','phase12','E12_20261218_203201','case1.csv'));
queries=["我想知道到达人数","我想知道排队人数","我想知道受阻人数","我想知道封路数","我想知道雨强","预测十分钟后到达人数","打开道路"];
R=table;
for minute=0:60
    if minute>0,c.step();end
    if ~ismember(minute,[0 28 45 60]),continue;end
    s=c.getSnapshot();pending=c.pending;vals=[s.arrived s.waiting s.trapped s.closedRoads s.rain_mmph NaN NaN];
    assert(max(abs(vals(1:5)-A{minute+1,{'arrived','waiting','blocked','closed','rain_mmph'}}))<1e-7);
    for j=1:numel(queries)
        r=askFlood(c,queries(j));assert(r.accepted==(j<=5)&&isequaln(vals(j),r.value));
        assert(isequaln(s,c.getSnapshot())&&pending==c.pending);
        R=[R;table(minute,j,queries(j),r.id,r.accepted,r.value,vals(j),r.field,'VariableNames',...
          {'minute','test','question','suggestion','answered','value','reference','field'})]; %#ok<AGROW>
    end
    fprintf('Minute %d verified.\n',minute)
end
writetable(R,fullfile(out,'live.csv'),'Encoding','UTF-8');clear guard;
end


