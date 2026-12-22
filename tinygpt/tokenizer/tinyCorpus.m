function D=tinyCorpus(c)
%TINYCORPUS RainText-1. Each synthetic event has four independently usable
% descriptions. Split on the whole event before fitting the vocabulary.
rngSplit=RandStream('mt19937ar','Seed',c.splitSeed);
N=160;idx=randperm(rngSplit,N);
group=repmat("train",N,1);group(idx(129:144))="validation";group(idx(145:end))="test";
area=["东区","西区","南区","北区","中区"];trend=["缓慢上升","逐渐回落","基本稳定","持续上升"];
rain=["小雨","中雨","大雨","暴雨"];item=["路口","桥下","广场","街道"];
records=strings(4*N,1);event=repelem((1:N)',4);topic=repmat((1:4)',N,1);
for i=1:N
    % A full factorial of zone, weather, trend and replicate. All numbers
    % here are artificial textual features, unrelated to the physics solver.
    u=i-1;a=area(1+mod(u,5));b=rain(1+mod(floor(u/5),4));h=trend(1+mod(floor(u/20),4));
    loc=item(1+mod(u+floor(u/5),4));code=compose("%03d",i);
    mm=compose("%02d",mod(i*17,87)+5);m3=compose("%03d",mod(31*i,840)+100);
    people=compose("%03d",100+mod(i*43,790));minute=compose("%02d",mod(i*7,90));
    tag="模拟记录："+code+"号事件，"+a;
    records(4*i-3:4*i)=[tag+"出现"+b+"，第"+minute+"分钟，"+loc+"积水深度为"+mm+"毫米，水位"+h+"。";...
        tag+"管网蓄水量为"+m3+"立方米，水位"+h+"。本轮记录来自排水仿真。";...
        tag+"累计到达避难点"+people+"人。第"+minute+"分钟，"+loc+"仍有人员排队。";...
        tag+"降雨类型为"+b+"，"+loc+"水位"+h+"。本次结果仅供教学演示。"];
end
raw=table(event,topic,group(event),records,'VariableNames',{'event','topic','split','text'});
assert(numel(unique(records))==height(raw));
train=raw.split=="train";vocab=unique(char(join(records(train),"")),'sorted');
D=struct('raw',raw,'vocab',vocab,'V',numel(vocab)+4,'pad',1,'bos',2,'eos',3,'unk',4);
D.X=ones(c.context,height(raw));D.Y=D.X;
for i=1:height(raw)
    ids=tinyEncode(D,records(i));n=numel(ids)+1;assert(n<=c.context);
    D.X(1:n,i)=[2 ids]';D.Y(1:n,i)=[ids 3]';
end
D.train=find(train);D.validation=find(raw.split=="validation");D.test=find(raw.split=="test");
assert(~any(D.Y(:)==4),'Tiny:OOV','Unexpected out-of-vocabulary character. Check split.');
end
