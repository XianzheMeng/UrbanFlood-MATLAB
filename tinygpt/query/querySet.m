function [T,labels]=querySet
%QUERYSET Hold out wording by frame and by noun phrase, not by random rows.
labels=["累计到达人数" "入口排队人数" "当前受阻人数" "封闭道路条数" "当前雨强" "超出范围"];
terms=["到达人数","已到达人数","累计到达","抵达避难点的人数","已经到达的人","到达总人数";...
       "排队人数","等待进路的人数","入口排队人数","排队等候的人","入口等待人数","还在排队的人数";...
       "受阻人数","当前受阻人数","路上受阻的人数","受阻人员","被阻人数","仍然受阻的人数";...
       "封路数","封闭道路数","封路条数","已封闭的道路","关闭路段数","封闭道路条数";...
       "雨强","降雨强度","当前雨强","降雨速率","雨强数值","每小时雨强";...
       "启动水泵","未来雨量","修改路线","打开道路","确认方案","调高泵量"];
patterns=["@" "请查询@" "@是多少" "告诉我@" "查看@" "现在的@呢" "查询一下@" "请给出@吧" "显示一下@" "我想知道@"];
rows=strings(0,3);
for j=1:6
    for k=1:6
        for h=1:10
            if k<=4 && h<=6
                split="train";
            elseif k<=4 && h<=8
                split="validation";
            elseif k<=4
                split="frame";
            elseif h>8
                split="joint";
            else
                continue
            end
            rows(end+1,:)=[split,replace(patterns(h),"@",terms(j,k)),string(j)]; %#ok<AGROW>
        end
    end
end
hard=["多少人抵达了","有几人到避难点了","队伍有多长","几个人在等着进路",...
    "有几个人走不了","多少人被挡住了","有几条路不通","多少路段封了",...
    "雨下得多大","每小时下多少毫米","明天会下雨吗","把水泵停掉",...
    "不要报雨强","预测十分钟后到达人数","排队人数和到达人数","把封闭道路全部打开"];
for j=1:numel(hard)
    rows(end+1,:)=["stress",hard(j),string(min(6,ceil(j/2)))]; %#ok<AGROW>
end
T=table(rows(:,1),rows(:,2),str2double(rows(:,3)),'VariableNames',{'split','question','target'});
assert(numel(unique(T.question))==height(T));
end
