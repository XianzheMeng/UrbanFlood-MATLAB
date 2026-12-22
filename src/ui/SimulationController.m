classdef SimulationController < handle
%SIMULATIONCONTROLLER Atomic minute steps. Views receive value snapshots only.
properties(SetAccess=private)
    root
    frame=1
    running=false
    scenario="S04"
    logFile
    folder
    version
    pending=""
    period_s
    stats
    curve
    settings
end
properties(Access=private)
    B
    X
    ticket
    session
    testMode
end
methods
    function o=SimulationController(root,testMode,folder)
        if nargin<2,testMode=false;end
        if nargin<3,folder=fullfile(root,'logs','app',string(java.util.UUID.randomUUID));end
        o.root=string(root);o.testMode=testMode;o.folder=string(folder);
        [ok,~,id]=mkdir(folder);assert(ok&&isempty(id),'UI:Folder','会话目录已存在或不可写');
        o.logFile=fullfile(o.folder,'events.jsonl');
        o.B=liveSetup(root);c=o.B.cfg;o.period_s=c.period_s;
        file=fullfile(root,'reports','phase9',c.mpc,'statistics.csv');
        assert(strcmp(shaRain(file),c.statisticsHash));o.stats=readtable(file,'TextType','string');
        file=fullfile(root,'reports','phase11',c.tiny,'d64_s25111','curve.csv');
        assert(strcmp(shaRain(file),c.curveHash));o.curve=readtable(file);
        o.configure(c.scenario,c.pumpPercent,c.roadPercent,c.inletOff);
    end
    function configure(o,id,pump,capacity,inlet)
        assert(~o.running,'UI:Running','请先暂停再修改场景');
        next=liveInit(o.B,id,pump,capacity,inlet);
        o.X=next;o.settings=next.settings;o.scenario=string(id);o.frame=1;
        o.invalidate();o.write("INIT",o.settings);
    end
    function setScenario(o,v)
        o.configure(v,100,100,0);
    end
    function start(o)
        assert(o.frame<121,'UI:End','已到终点，请先重置');
        o.invalidate();o.running=true;o.write("START",struct);
    end
    function pause(o)
        o.running=false;o.write("PAUSE",struct);
    end
    function tick(o)
        if o.running,o.advance();end
    end
    function s=step(o)
        o.running=false;o.advance();s=o.getSnapshot();
    end
    function s=reset(o)
        o.running=false;q=o.settings;o.configure(o.scenario,q.pumpPercent,q.roadPercent,q.inletOff);
        o.write("RESET",struct);s=o.getSnapshot();
    end
    function s=getSnapshot(o)
        x=o.X;k=x.k;M=x.L.mpc;r=x.R;C=x.counts;
        s=struct('frame',k,'time_s',x.time,'rain_mmph',x.L.rain(k),'population',height(o.B.P),...
            'arrived',C(5),'waiting',C(4),'trapped',C(6),'unresolved',C(8),'risk_person_min',x.risk,...
            'roadState',r.stateCode(k,:),'roadDepth_m',r.depth_m(k,:),'closedRoads',nnz(r.stateCode(k,:)==4),...
            'counts',C,'shelterOccupancy',x.occupancy,'city',o.B.city,'depth',reshape(x.h,o.B.m.shape),...
            'storage',x.v,'flow',x.q,'pump',x.on,'capacity',x.g.cap,'track',x.track(1:k,:),...
            'error',x.error,'settings',o.settings,'names',M.names,'selected',"结束",'scores',nan(1,5),...
            'valid',false(1,5),'reasons',repmat("结束",1,5),'version',o.version);
        [~,s.cumulativeRain]=rainAt(x.f.p,x.time);
        s.wetArea=nnz(x.h>=.05)*o.B.m.A;
        s.pumpLabel="泵关闭";if x.on,s.pumpLabel="泵开启";end
        if k<=120
            s.selected=M.selected(k);s.valid=M.valid(k,:);s.scores=M.objective(k,:);
            s.scores(~s.valid)=NaN;s.reasons=M.reason(k,:);
        end
    end
    function r=decisionSummary(o)
        s=o.getSnapshot();r=struct('status',"GPT_NOT_CONFIGURED",'text',"GPT 未配置，MATLAB 规则可用",...
            'time_s',s.time_s,'arrived',s.arrived,'rain_mmph',s.rain_mmph);
        o.write("SUMMARY",r);
    end
    function r=query(o,name,args)
        assert(~o.running&&o.frame<121,'UI:State','请在第 0 至 119 分钟暂停后查询');
        assert(any(string(name)==["compareEvacuationPlans","validatePlan","forecastRainfallScenario",...
            "runCounterfactualScenario","getSimulationSummary","getRoadStatus","getShelterStatus"]),...
            'UI:Tool','当前页面不支持该工具');
        if isempty(o.session)
            x=o.X;k=x.k;j=1+(k-1)*6;
            d=struct('R',x.R,'L',x.L,'o',x.opt,'c',o.B.person,'k',k,'j',j,'base',x.L.mpc,...
                'version',o.version,'cfg',o.B.decision);
            d.Z.P=o.B.P;d.Z.counts(j,:)=x.counts;d.Z.occupancy(j,:)=x.occupancy';
            if j>1,d.Z.queue(j-1,:)=x.before.backlog;end
            mode="LOCAL";if o.testMode,mode="TEST";end
            o.session=DecisionSession(d,tempname(o.folder),mode);
        end
        z=o.session.call(name,args,o.version);o.write("TOOL",z);
        assert(z.code=="OK",'UI:Rejected','工具请求被拒绝 %s',z.code);r=z.data;
        if string(name)=="validatePlan"
            o.pending=r.proposal;o.ticket=r;
        end
    end
    function r=review(o,proposal,version,choice)
        % Only a test session can supply an affirmative choice programmatically.
        if ~o.testMode&&choice~="REJECT",choice="INVALID";end
        r=o.finishReview(proposal,version,choice);
    end
    function r=requestReview(o,fig)
        assert(~o.running&&o.pending~="",'UI:Pending','请先校验方案');
        proposal=o.pending;v=o.version;plan=o.ticket.plan;
        answer=uiconfirm(fig,"当前仅在副本中模拟一分钟。候选 "+plan+...
            "，起点 "+(o.frame-1)+" min。是否确认？","人工审批",...
            'Options',{'确认模拟','拒绝'},'DefaultOption',2,'CancelOption',2);
        choice="REJECT";if strcmp(answer,'确认模拟'),choice="APPROVE";end
        r=o.finishReview(proposal,v,choice);
    end
end
methods(Access=private)
    function r=finishReview(o,proposal,version,choice)
        r=struct('proposal',proposal,'version',version,'choice',choice,'mode',"LOCAL",'code',"DENIED");
        if o.testMode,r.mode="TEST";end
        ok=~o.running&&o.pending~=""&&o.pending==proposal&&version==o.version;
        if ~ok||~any(choice==["APPROVE","REJECT"]),o.write("REVIEW",r);return;end
        t=o.ticket;o.pending="";r.plan=t.plan;r.code="REJECTED";
        if choice=="APPROVE"
            r.code="CONFIRMED";o.write("REVIEW",r);
            branch=o.X;branch.people=branch.before;
            i=find(branch.L.mpc.names==t.plan);
            branch=livePeople(branch,o.B,0,i);branch=liveAdvance(branch,o.B);
            r.code="SIMULATED";r.newArrivals=branch.counts(5)-o.X.counts(5);
            r.riskIncrement=branch.risk-o.X.risk;r.to_s=branch.time;
        end
        o.write("REVIEW",r);o.invalidate();
    end
end
methods
    function z=generate(o,prompt,temp,seed)
        assert(~o.running,'UI:Running','请暂停后再生成');
        validateattributes(temp,{'double'},{'scalar','>=',.1,'<=',2});
        validateattributes(seed,{'double'},{'scalar','integer','>=',0,'<=',999999});
        assert(strlength(prompt)>0&&strlength(prompt)<=63,'UI:Prompt','提示词须为 1 至 63 个字符');
        z=tiny_demo(prompt,temp,seed,fullfile(o.root,'reports','phase11',o.B.cfg.tiny));o.write("TINY",z);
    end
    function file=export(o)
        s=o.getSnapshot();T=array2table(s.track,'VariableNames',{'minute','rain_mmph','maxDepth_m',...
            'storage_m3','pumpTotal_m3','arrived','waiting','blocked','unresolved','risk_weightedPersonMin',...
            'closed','peakResidual_m3','tank_m3'});
        file=fullfile(o.folder,"trace_"+o.version+".csv");writetable(T,file);
        o.write("EXPORT",struct('file',file,'settings',o.settings));
    end
    function write(o,kind,data)
        decisionLog(o.logFile,struct('time',string(datetime('now','TimeZone','UTC','Format','yyyy-MM-dd HH:mm:ss.SSS Z')),...
            'kind',kind,'frame',o.frame,'scenario',o.scenario,'version',o.version,'data',data));
    end
    function close(o)
        o.running=false;o.invalidate();o.write("CLOSE",struct);
    end
end
methods(Access=private)
    function advance(o)
        next=liveAdvance(o.X,o.B);o.X=next;o.frame=next.k;o.invalidate();
        if o.frame==121,o.running=false;end
        o.write("STEP",struct('track',next.track(next.k,:)));
    end
    function invalidate(o)
        o.session=[];o.pending="";o.ticket=[];o.version=string(java.util.UUID.randomUUID)+"_k"+o.frame;
    end
end
end



