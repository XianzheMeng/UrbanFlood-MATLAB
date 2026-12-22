function r=askFlood(c,q)
%ASKFLOOD Neural field suggestion followed by a read-only, typed MATLAB call.
assert(~c.running && c.frame<121,'Flood:Paused','请在第 0 至 119 分钟暂停后查询');
root=fileparts(mfilename('fullpath'));old=path;guard=onCleanup(@()path(old));
addpath(genpath(fullfile(root,'tinygpt')));
a=load(fullfile(root,'reports','intent','query.mat'),'model');q=strip(string(q));
assert(isscalar(q)&&strlength(q)>0&&strlength(q)<=60,'Flood:Question','请输入 1 至 60 字的单项问题');
[id,score,oov]=queryInfer(a.model,q);
[ok,note]=queryGuard(q,id,score);
r=struct('question',q,'label',a.model.labels(id),'id',id,'score',score,'unknown',oov,...
    'accepted',ok,'frame',c.frame,'field',"",'value',NaN,'text',note);
if ok
    fields=["arrived","awaitingEntry","blocked","closed","rain_mmph"];
    units=["人","人","人","条","mm/h"];
    x=c.query("getSimulationSummary",struct());
    assert(x.time_s==(c.frame-1)*60);
    r.field=fields(id);r.value=x.(r.field);
    if id==5,val=compose("%.2f",r.value);else,val=string(r.value);end
    r.text=compose("第 %d 分钟 · 全城仿真值",c.frame-1)+newline+r.label+"  "+val+" "+units(id)+newline+"来源  MATLAB / "+r.field;
end
c.write("LOCAL_QUERY",r);
end
