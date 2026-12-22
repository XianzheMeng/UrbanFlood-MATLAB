function [ok,reason]=queryGuard(q,id,score)
%QUERYGUARD Only answer explicit, single current-city measurements.
% This syntax check does not select the field. The learned class does.
reason="请单独查询当前全城指标，例如“我想知道排队人数”。";
ok=false;q=strip(string(q));
if id==6||score<.95,return;end
% Positive grammar instead of trying to enumerate every possible command.
prefix="^(请查询|查询一下|查询|告诉我|查看|请给出|显示一下|我想知道|请问|请报|报一下|显示|查一下|请告诉我)?";
scope="(现在的|现在|此刻|目前|当前|全城|全市|此时的|全城当前)?";
quantity="(到达人数|已到达人数|累计到达|累计到达人数|抵达避难点的人数|已经到达的人|到达总人数|抵达人数|排队人数|等待进路的人数|入口排队人数|排队等候的人|入口等待人数|还在排队的人数|受阻人数|当前受阻人数|路上受阻的人数|受阻人员|被阻人数|仍然受阻的人数|封路数|封闭道路数|封路条数|已封闭的道路|关闭路段数|封闭道路条数|雨强|降雨强度|当前雨强|降雨速率|雨强数值|每小时雨强)";
suffix="(是多少|有多少|有多少人|呢|吧|多少)?[？?。]?$";
if isempty(regexp(char(q),char(prefix+scope+quantity+suffix),'once')),return;end
ok=true;reason="当前全城仿真值";
end
