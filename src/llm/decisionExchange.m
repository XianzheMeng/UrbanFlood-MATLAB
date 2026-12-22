function reply=decisionExchange(s,message)
%DECISIONEXCHANGE Local structured transport. No automatic outbound traffic.
% A model may ask for a tool, cite one scalar, or declare missing information.
% Only validated structured data reach the UI. Free text has no authority.
reply=struct('status',"UNKNOWN",'text',"缺少可复核证据",'result',struct);
if isstruct(message)&&isscalar(message)
    keys=sort(string(fieldnames(message)));
    if isequal(keys,["args";"tool";"version"])
        r=s.call(message.tool,message.args,message.version);
        reply.status=r.code;reply.result=r;reply.text=r.kind+" / "+r.request;
    elseif isequal(keys,["field";"kind";"request";"unit";"value";"version"])
        log=fullfile(s.folder,'tools.jsonl');
        if isfile(log)
            rows=readlines(log,'EmptyLineRule','skip','Encoding','UTF-8');
            rec=arrayfun(@(x)jsondecode(x),rows);
            label=decisionClaim(message,rec,s.settings);reply.status=label;
            if label=="MATCH"
                r=rec(string({rec.request})==string(message.request));value=r.data.(message.field);
                reply.text=string(r.kind)+" / "+string(r.request)+" / "+string(message.field)+" = "+...
                    compose("%.17g",value)+" "+string(message.unit);
            end
        end
    end
end
decisionLog(fullfile(s.folder,'exchange.jsonl'),struct('source',"STRUCTURED_INPUT",'time',string(datetime('now')),...
    'promptVersion',s.settings.promptVersion,'input',message,'reply',reply));
end
