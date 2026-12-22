function [rec,C]=decisionDemo(s,cfg)
%DECISIONDEMO Deterministic offline questions. No model or API traffic.
S=decisionSchema;assert(isequal([S.name],string(cfg.cases(:))'));
q={1,struct,"汇总当前仿真";...
    2,struct('region',"NW"),"统计西北片区出发的人群";...
    3,struct('road',12),"查询道路";4,struct('shelter',2),"查询避难点";...
    5,struct('node',26),"排水节点蓄量";6,struct('lead_min',10),"查询降雨预测与持续性基准";...
    7,struct('capacityPct',80),"降低通行能力会怎样";7,struct('capacityPct',120),"提高通行能力会怎样";...
    8,struct,"选择综合代价最低的可行候选"};
for v=split(S(9).domain,"|")'
    q(end+1,:)={9,struct('plan',v),"比较候选 "+v}; %#ok<AGROW>
end
q=[q;{10,struct('plan',"progressive"),"校验渐进方案";10,struct('plan',"risk"),"校验风险方案";11,struct,"导出本次工具证据"}];
rec=struct([]);C=table;file=fullfile(s.folder,'dialog.jsonl');
for i=1:size(q,1)
    spec=S(q{i,1});r=s.call(spec.name,q{i,2},s.version);
    assert(r.code=="OK",'Decision:Demo','%s %s',r.tool,r.code);if i==1,rec=r;else,rec(i)=r;end
    answer=r.kind+" / "+r.request+" / ";
    for key=string(fieldnames(r.data))'
        val=r.data.(key);unit=spec.output.(key);
        if isnumeric(val)
            claim=struct('request',r.request,'version',r.version,'kind',r.kind,'field',key,'unit',unit,'value',val);
            for challenge=["original","offset","unknown"]
                probe=claim;
                if challenge=="offset",probe.value=val+1;end
                if challenge=="unknown",probe.request="UNKNOWN";end
                label=decisionClaim(probe,rec,cfg);
                C=[C;table(challenge,r.request,probe.request,r.kind,key,unit,val,probe.value,label,...
                    'VariableNames',{'test','source','request','kind','field','unit','raw','claim','verdict'})]; %#ok<AGROW>
            end
            answer=answer+key+"="+compose("%.17g",val)+" "+unit+"  ";
        else
            answer=answer+key+"="+string(val)+"  ";
        end
    end
    decisionLog(file,struct('source',"MATLAB_RULE",'promptVersion',cfg.promptVersion,'question',q{i,3},...
        'version',s.version,'time',r.time,'request',r.request,'answer',answer));
end
writetable(C,fullfile(s.folder,'claims.csv'));
end

