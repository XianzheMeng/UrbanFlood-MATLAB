function reply=decisionDialog(s,question,provider)
%DECISIONDIALOG Structured model transport, or local deterministic analysis.
% The optional trusted provider receives only a plain record and returns
% a tool call, a single typed citation, or an unknown response. Never eval.
assert(isscalar(string(question)));question=string(question);
chat=fullfile(s.folder,'conversation.jsonl');
if nargin<3
    % Explicit offline fallback. Each supported intent uses fresh tool data.
    if contains(question,"降雨")
        name="forecastRainfallScenario";args=struct('lead_min',10);
    elseif contains(question,"方案")
        name="optimizeEvacuationPlan";args=struct;
    elseif contains(question,"状态")||contains(question,"到达")
        name="getSimulationSummary";args=struct;
    else
        reply=struct('status',"UNKNOWN",'text',"GPT 未配置。规则支持状态、降雨、方案，其他问题缺少证据。");
        decisionLog(chat,struct('source',"RULE",'question',question,'reply',reply));return
    end
    r=s.call(name,args,s.version);
    reply=struct('status',r.code,'text',"GPT 未配置 | MATLAB 规则 | 合成示例 | "+r.kind+" | "+r.request+" | "+jsonencode(r.data));
    decisionLog(chat,struct('source',"RULE",'question',question,'reply',reply));return
end
assert(isa(provider,'function_handle'));
packet=struct('prompt',s.settings.prompt,'revision',s.settings.promptVersion,...
    'question',question,'version',s.version,'schema',decisionSchema,'history',{{}});
decisionLog(chat,struct('source',"USER_INPUT",'question',question,'version',s.version));
for turn=1:8
    message=provider(packet);
    reply=decisionExchange(s,message);
    if ~isfield(reply.result,'request')||reply.status~="OK",return;end
    packet.history{end+1}=reply.result;
end
reply=struct('status',"LIMIT",'text',"超过本轮工具调用上限，未形成可核验结论");
decisionLog(chat,reply);
end
