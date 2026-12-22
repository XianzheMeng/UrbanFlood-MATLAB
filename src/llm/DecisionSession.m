classdef DecisionSession < handle
%DECISIONSESSION One immutable simulation snapshot per session.
% Expose ONLY call() through a tool adapter. review() is local and interactive.
properties(SetAccess=private)
    version
    folder
    mode
    settings
end
properties(Access=private)
    D
    S
    serial=0
    pending=""
    index=0
    complete=false
    nonce
end
methods
    function obj=DecisionSession(D,folder,mode)
        if nargin<3,mode="LOCAL";end
        assert(any(mode==["LOCAL","TEST"]));obj.mode=string(mode);obj.settings=D.cfg;
        [ok,~,id]=mkdir(folder);assert(ok&&isempty(id),'Decision:Exists','Use a fresh session folder.');
        obj.folder=string(folder);obj.nonce=string(java.util.UUID.randomUUID);obj.D=D;obj.S=decisionSchema;obj.version=D.version;
        decisionLog(fullfile(folder,'schema.json'),obj.S);
    end
    function r=call(obj,name,args,version)
        % Inputs are scalar JSON values or closed objects from jsondecode.
        t=tic;obj.serial=obj.serial+1;rid=compose("Q%04d",obj.serial);
        r=struct('request',rid,'time',stamp(),'version',obj.version,'requestedVersion',version,...
            'tool',name,'args',args,'kind',"rejection",'code',"TOOL",'data',struct,'elapsed_ms',0);
        if isWord(name)&&any(string(name)==[obj.S.name])
            s=obj.S([obj.S.name]==string(name));
            if ~isWord(version)||string(version)~=obj.version||obj.complete
                r.code="VERSION";
            elseif ~accept(s,args)
                r.code="SCHEMA";
            else
                try
                    x=obj.dispatch(s.name,args,rid);
                    verifyOutput(s,x);r.data=x;r.kind=s.kind;r.code="OK";
                catch err
                    r.code="INTERNAL";
                    decisionLog(fullfile(obj.folder,'errors.jsonl'),struct('request',rid,'id',err.identifier,'message',err.message));
                end
            end
        end
        r.elapsed_ms=1000*toc(t);
        decisionLog(fullfile(obj.folder,'tools.jsonl'),r);
        if r.code=="OK"&&s.name=="validatePlan"&&x.valid
            obj.pending=x.proposal;obj.index=find(obj.D.base.names==x.plan);
        end
    end
    function a=review(obj,proposal,version,varargin)
        % No choice parameter is accepted in a local user session.
        choice="INVALID";matched=isWord(proposal)&&isWord(version)&&...
            string(version)==obj.version&&obj.pending~=""&&string(proposal)==obj.pending;
        if obj.mode=="TEST"&&isscalar(varargin) && isWord(varargin{1})
            choice=string(varargin{1});
        elseif matched&&obj.mode=="LOCAL"&&isempty(varargin)
            fprintf('合成仿真 | %s | %s | 从 %g 秒开始独立回放一分钟。\n',proposal,obj.D.base.names(obj.index),obj.D.R.time_s(obj.D.k));
            choice=string(input('请输入 APPROVE 确认，其他输入均为拒绝 > ','s'));
            if choice~="APPROVE",choice="REJECT";end
        end
        a=struct('proposal',proposal,'version',version,'current',obj.version,'time',stamp(),...
            'mode',obj.mode,'choice',choice,'code',"DENIED",'branch',struct);
        if matched&&any(choice==["APPROVE","REJECT"])
            obj.pending="";a.code="REJECTED";
            if choice=="APPROVE"
                a.code="CONFIRMED";
                decisionLog(fullfile(obj.folder,'reviews.jsonl'),a);
                a.branch=decisionBranch(obj.D,obj.index);a.code="SIMULATED";obj.complete=true;
            end
        end
        decisionLog(fullfile(obj.folder,'reviews.jsonl'),a);
    end
end
methods(Access=private)
    function x=dispatch(obj,name,a,rid)
        d=obj.D;M=d.base;k=d.k;j=d.j;R=d.R;Z=d.Z;
        switch name
            case "getSimulationSummary"
                x=struct('time_s',R.time_s(k),'population',height(Z.P),'arrived',Z.counts(j,5),...
                    'awaitingEntry',Z.counts(j,4),'blocked',Z.counts(j,6),'closed',nnz(R.stateCode(k,:)==4),'rain_mmph',d.L.rain(k));
            case "getRegionState"
                b=R.city.buildings;zone=string(a.region);
                include=(b.x_m>=500)==endsWith(zone,"E") & (b.y_m>=500)==startsWith(zone,"N");
                people=include(Z.P.buildingID);
                x=struct('region',zone,'populationByOrigin',nnz(people),'arrivedByOrigin',nnz(people & Z.history.state(:,j)==5),'buildings',nnz(include));
            case "getRoadStatus"
                i=a.road;x=struct('road',i,'depth_m',R.depth_m(k,i),'flow_mps',R.speed_mps(k,i),...
                    'state',double(R.stateCode(k,i)),'capacity_ppm',R.capacity_ppm(k,i));
            case "getShelterStatus"
                i=a.shelter;beds=R.city.shelters;
                x=struct('shelter',i,'occupied',Z.occupancy(j,i),'capacity',beds.capacity(i),'open',beds.open(i),'safety',beds.safety(i));
            case "getDrainageStatus"
                i=a.node;x=struct('node',i,'storage_m3',d.z.nodeFrames(k,i),'capacity_m3',d.z.g.cap(i),'pumpOn',logical(d.z.pumpFrames(k)));
            case "forecastRainfallScenario"
                ref="UNASSESSED";if a.lead_min==10,ref="PERSISTENCE";end
                x=struct('lead_min',a.lead_min,'rain_mmph',M.rain(k,a.lead_min),'persistence_mmph',d.L.rain(k),'reference',ref,'validation',"EXPLORATORY_ONLY");
            case "runCounterfactualScenario"
                T=decisionSolve(d,a.capacityPct);
                x=struct('capacityPct',a.capacityPct,'best',T.selected(k),'score',T.score(k),'arrivals10',T.arrivals(k,T.pick(k)));
            case "optimizeEvacuationPlan"
                x=struct('best',M.selected(k),'score',M.score(k),'feasible',nnz(M.valid(k,:)),'arrivals10',M.arrivals(k,M.pick(k)),...
                    'microArrivals10',decisionMicroForecast(d,k));
            case {"compareEvacuationPlans","validatePlan"}
                i=find(M.names==string(a.plan));
                [v,why]=checkPlan(R,k,double(M.candidateEdge(:,i,k)),double(M.candidateNext(:,i,k)),M.mass(:,k),M.occupied(:,k));
                assert(v==M.valid(k,i)&&why==M.reason(k,i));
                x=struct('plan',M.names(i),'valid',v,'reason',why);
                if name=="validatePlan"
                    x.proposal="";if v,x.proposal=obj.nonce+"-"+rid+"-"+x.plan+"-k"+k;end
                elseif v
                    u=squeeze(M.metrics(k,i,:));x.score=M.objective(k,i);x.mean_s=u(2);
                    x.p95_s=u(3);x.risk_s=u(4);x.queue_s=u(8);x.arrivals10=M.arrivals(k,i);
                end
            case "exportDecisionReport"
                % Export the already logged prefix. The caller supplies no path.
                file=rid+"-report.jsonl";target=fullfile(obj.folder,file);
                decisionLog(target,struct('simulation',"S04",'status',"SIMULATION_ONLY",'version',obj.version,...
                    'gpt',"NOT_CONFIGURED",'notice',"合成示例，安全性未核实，禁止用于现场决策"));
                lines=strings(0,1);source=fullfile(obj.folder,'tools.jsonl');
                if isfile(source),lines=readlines(source,'EmptyLineRule','skip','Encoding','UTF-8');end
                for line=lines'
                    q=jsondecode(line);if strcmp(q.code,'OK'),decisionLog(target,q);end
                end
                x=struct('file',file,'sha256',string(shaRain(target)));
        end
    end
end
end
function yes=isWord(v)
yes=(ischar(v)&&isrow(v))||(isstring(v)&&isscalar(v)&&~ismissing(v));
end
function ok=accept(s,a)
ok=isstruct(a)&&isscalar(a);if ~ok,return;end
keys=fieldnames(a);if s.input=="",ok=isempty(keys);return;end
ok=isscalar(keys)&&string(keys{1})==s.input;if ~ok,return;end
v=a.(s.input);
if contains(s.domain,":")
    b=str2double(split(s.domain,":"));
    ok=isnumeric(v)&&isscalar(v)&&isreal(v)&&isfinite(v)&&v==fix(v)&&v>=b(1)&&v<=b(2);
else
    ok=isWord(v)&&any(string(v)==split(s.domain,"|"));
end
end
function verifyOutput(s,x)
types=s.output;
if s.name=="compareEvacuationPlans"&&~x.valid,types=s.rejectedOutput;end
assert(isequal(sort(fieldnames(types)),sort(fieldnames(x))));
for key=string(fieldnames(types))'
    v=x.(key);
    switch types.(key)
        case "text",assert(isWord(v));
        case "bool",assert(islogical(v)&&isscalar(v));
        otherwise,assert(isnumeric(v)&&isscalar(v)&&isreal(v)&&isfinite(v));
    end
end
end
function t=stamp
t=string(datetime('now','TimeZone','UTC','Format','yyyy-MM-dd HH:mm:ss.SSS Z'));
end





