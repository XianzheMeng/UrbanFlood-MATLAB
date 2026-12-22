classdef UrbanFloodApp < matlab.apps.AppBase
%URBANFLOODAPP Programmatic App Designer application. No solver in callbacks.
properties(SetAccess=private)
    UIFigure
    Tabs
    Controller
    widgets
    busy=false
end
properties(Access=private)
    Timer
    pages
    axesList
    notes
    readouts
    traces
    labels
    shown=1
    message="就绪"
    decisionText=""
    sample="输入提示词，读取本地模型。"
    closing=false
end
methods
    function a=UrbanFloodApp(root,vis,controller,host)
        if nargin<3||isempty(controller),controller=SimulationController(root);end
        a.Controller=controller;
        if nargin==4
            a.UIFigure=host;
        else
            a.UIFigure=uifigure('Visible','off','Position',[30 40 1280 778],...
            'Name','城市暴雨内涝与人员疏散','Color',[1 1 1]);
        end
        a.UIFigure.CloseRequestFcn=@(~,~)delete(a);
        a.build();if nargin<4,registerApp(a,a.UIFigure);end
        a.Timer=timer('ExecutionMode','fixedSpacing','Period',controller.period_s,'BusyMode','drop',...
            'TimerFcn',@(~,~)a.act("tick"),'Name','UrbanFloodMinute');
        drawnow;a.refresh();drawnow;a.UIFigure.Visible=vis;
    end
    function delete(a)
        if a.closing,return;end
        a.closing=true;
        if ~isempty(a.Timer)&&isvalid(a.Timer),stop(a.Timer);delete(a.Timer);end
        if ~isempty(a.Controller)&&isvalid(a.Controller),a.Controller.close();end
        if ~isempty(a.UIFigure)&&isvalid(a.UIFigure),delete(a.UIFigure);end
    end
    function navigate(a,i)
        a.pages(a.shown).Visible='off';a.shown=i;
        for j=1:8
            if i==j
                a.Tabs(j).BackgroundColor=[.1 .1 .1];a.Tabs(j).FontColor=[1 1 1];
            else
                a.Tabs(j).BackgroundColor=[.96 .96 .96];a.Tabs(j).FontColor=[0 0 0];
            end
        end
        a.pages(i).Visible='on';a.refresh();
    end
    function act(a,action)
        if a.busy||a.closing,return;end
        a.busy=true;guard=onCleanup(@()a.release());
        c=a.Controller;w=a.widgets;
        try
            w.status.Tooltip='';
            switch action
                case "start"
                    if c.running,return;end
                    c.start();a.decisionText="";a.message="逐分钟计算中";start(a.Timer);
                case "pause"
                    a.halt();a.message="已暂停";
                case "tick"
                    if ~c.running,return;end
                    c.tick();if ~c.running,stop(a.Timer);a.message="已完成 120 分钟";end
                case "step"
                    a.halt();c.step();a.decisionText="";a.message="单步完成";
                case "reset"
                    a.halt();c.reset();a.loadFields();a.decisionText="";a.message="已恢复初值";
                case "apply"
                    c.configure(w.rain.Value,w.pump.Value,w.capacity.Value,w.inlet.Value);
                    a.decisionText="";a.message="场景参数已应用";
                case "logs"
                    a.showLogs();return
                case "export"
                    file=c.export();a.message="已导出到日志目录";w.status.Tooltip=file;
                case "metric"
                    a.message="已切换历史指标";
                case "validate"
                    z=c.query("validatePlan",struct('plan',string(w.plan.Value)));
                    a.message="方案检查完成";if z.valid,a.decisionText="已通过硬约束检查，待人工确认。"+newline+"提案 "+z.proposal;
                    else,a.decisionText="拒绝候选    /    "+z.reason;end
                case "review"
                    assert(c.pending~="",'UI:Pending','请先校验方案');
                    a.showReview(c.requestReview(a.UIFigure));
                case "reject"
                    a.resolve(c.pending,c.version,"REJECT");
                case "plan"
                    a.message="候选方案已变更";
                    if c.pending~="",a.resolve(c.pending,c.version,"REJECT");end
                    a.decisionText="候选已改变，请重新校验。";
                case "forecast"
                    z=c.query("forecastRainfallScenario",struct('lead_min',10));
                    a.message="已生成教学预测";a.decisionText=compose("模型预测    /    10 min 后雨强 %.2f mm/h"+newline+"持续性参考 %.2f mm/h，教学试算",z.rain_mmph,z.persistence_mmph);
                case "whatif"
                    z=c.query("runCounterfactualScenario",struct('capacityPct',w.percent.Value));
                    a.message="假设情景已求解";a.decisionText=compose("假设情景    /    通行能力为当前的 %d%%"+newline+"优选 %s，代价 %.4f，分组预测新增 %d 人",z.capacityPct,z.best,z.score,z.arrivals10);
                case "ask"
                    z=askFlood(c,string(w.question.Value));
                    a.message="本地查询完成";a.decisionText=z.text;
                case "generate"
                    z=c.generate(string(w.prompt.Value),w.temp.Value,w.seed.Value);
                    a.message="本地生成完成";a.sample=z.source+newline+string(z.prompt)+z.generated+newline+"停止原因    "+z.stop;
                otherwise
                    error('UI:Action','未知操作');
            end
            a.refresh();
        catch err
            a.halt();a.message="错误    "+string(err.identifier);
            c.write("ERROR",struct('id',err.identifier,'message',err.message));
            a.syncControls();a.readouts(a.shown).Visible='off';a.notes(a.shown).Visible='on';a.notes(a.shown).Value=splitlines("操作未完成"+newline+string(err.message)+newline+"日志位置"+newline+c.logFile);
            w.status.Tooltip=string(err.message)+newline+c.logFile;
        end
    end
    function refresh(a)
        c=a.Controller;s=c.getSnapshot();i=a.shown;w=a.widgets;
        a.syncControls();
        drawTwin(a.axesList(i),i,s,c.stats,c.curve,string(w.metric.Value));
        
        a.labels(1).Text=compose("%.1f",s.rain_mmph);
        a.labels(2).Text=compose("%.3f",max(s.depth,[],'all'));
        a.labels(3).Text=compose("%d",s.closedRoads);
        a.labels(4).Text=compose("%d / %d",s.arrived,s.population);
        a.labels(5).Text=compose("%.1f",sum(s.storage));
        a.widgets.clock.Text=compose("%s  %03d / 120 min",c.scenario,s.time_s/60);
        a.widgets.clock.UserData=s.frame;
        if isgraphics(a.traces(i)),drawStrip(a.traces(i),i,s.track);end

        switch i
            case 1
                lines=["本分钟    /    合成示例数据";" ";compose("准备出发         %d 人",s.counts(2));...
                    compose("正在疏散         %d 人",s.counts(3));compose("排队等候       %d 人",s.waiting);...
                    compose("受阻人员       %d 人",s.trapped);compose("尚未到达       %d 人",s.population-s.arrived);...
                    " ";compose("累计风险   %.1f 加权人分钟",s.risk_person_min);...
                    compose("最大水量残差   %.2e m³",s.error);" ";"每步 1 分钟。暂停后可查询、审批或生成。"];
            case 2
                lines=["当前设置    /    "+c.scenario;compose("泵能力 %d%%    道路能力 %d%%",c.settings.pumpPercent,c.settings.roadPercent);...
                    compose("停用雨水口编号 %d  （0 表示全开）",c.settings.inletOff);...
                    "灰框为建筑。编辑参数后点击应用，将清空本次进度并重新初始化。"];
            case 3
                lines=["降雨过程    /    合成场景";" ";compose("累计输入雨深    %.2f mm",s.cumulativeRain);...
                    compose("水深 ≥ 5 cm 面积    %.0f m²",s.wetArea);compose("最大道路水深    %.3f m",max(s.roadDepth_m));...
                    " ";"灰框为建筑，用地表网格统计积水。所有时刻使用同一色标。"];
            case 4
                lines=["排水系统   /   "+s.pumpLabel;compose("池内蓄量    %.2f / %.0f m³",s.storage(26),s.capacity(26));...
                    compose("当前泵流量    %.2f m³/s",s.flow(end));compose("累计泵排    %.2f m³",s.track(end,5));...
                    " ";"箭头指向实际流向，线宽随绝对流量增大。灰线为管道，叉号为已停用的雨水口。"];
            case 5
                lines=["避难点     已到达 / 核定容量";" ";compose("点位 %d       %d / %d 人",(1:4)',s.shelterOccupancy,s.city.shelters.capacity);...
                    " ";compose("尚未到达       %d 人",s.population-s.arrived);"避难点安全状态尚无现场评估。"];
            case 6
                lines=["外部 GPT 未配置    /    本地模型可用";"当前最优    "+s.selected;...
                    "未评分的方案不能试行。";a.decisionText];
            case 7
                lines=["历史对照    /    S04 原始参数";"30 个配对种子，非本次实时结果。";...
                    "顺序为固定、距离、风险、贪心、MPC。";"图中区间来自历史配对实验。";...
                    " ";"顶部指标对应正在运行的场景。导出按钮保存该场景的分钟序列。"];
            case 8
                lines=["文本生成    /    本地教学模型";"自由续写不参与仿真。状态查询见智能决策页。";a.sample];
        end
        showReport(a,i,splitlines(join(lines,newline)));
    end
end
methods(Access=private)
    function showReport(a,i,lines)
        % Escape even locally generated or user-entered text before layout.
        if any(strlength(lines)>48) || sum(max(1,ceil(strlength(lines)/20)))>max(6,floor((a.UIFigure.Position(4)-400)/22)) || ...
                (i==6 && sum(max(1,ceil(strlength(lines)/20)))>8)
            a.readouts(i).Visible='off';a.notes(i).Value=lines;a.notes(i).Visible='on';return
        end
        a.notes(i).Visible='off';a.readouts(i).Visible='on';
        lines=replace(lines,["&" "<" ">"],["&amp;" "&lt;" "&gt;"]);
        content=join(lines,"<br>");
        a.readouts(i).Text="<html><div style=""padding:7px 9px; font-family:'Times New Roman','SimSun',serif; font-size:16px; line-height:1.35; white-space:pre-wrap; overflow-wrap:anywhere;"">"+content+"</div></html>";
    end
    function release(a)
        a.busy=false;
    end
    function halt(a)
        if strcmp(a.Timer.Running,'on'),stop(a.Timer);end
        if a.Controller.running,a.Controller.pause();end
    end
    function resolve(a,id,v,choice)
        a.showReview(a.Controller.review(id,v,choice));
    end
    function showReview(a,z)
        a.message="已记录审批结果";
        if z.code=="SIMULATED"
            a.decisionText=compose("独立分支新增到达 %d 人"+newline+"风险增加 %.2f 加权人分钟，主线未改变",z.newArrivals,z.riskIncrement);
        else
            a.decisionText="审批结果    "+z.code;
        end
    end
    function syncControls(a)
        c=a.Controller;w=a.widgets;idle=~c.running;valid=idle&&c.frame<121;
        for k=["rain","pump","capacity","inlet","apply","generate","export"]
            w.(k).Enable=idle;
        end
        for k=["ask","start","step","plan","validate","forecast","whatif","percent"]
            w.(k).Enable=valid;
        end
        w.review.Enable=valid&&c.pending~="";w.reject.Enable=w.review.Enable;
        w.pause.Enable=c.running;w.status.Text=a.message;
        if c.running,mode="运行";
        elseif c.frame>=121,mode="完成";
        elseif c.frame==1,mode="就绪";
        else,mode="暂停";end
        w.mode.Text=mode;
    end
    function loadFields(a)
        c=a.Controller;w=a.widgets;w.rain.Value=char(c.scenario);w.pump.Value=c.settings.pumpPercent;
        w.capacity.Value=c.settings.roadPercent;w.inlet.Value=c.settings.inletOff;
    end
    function showLogs(a)
        q=readlines(a.Controller.logFile,'Encoding','UTF-8','EmptyLineRule','skip');
        lines=["日志位置";a.Controller.logFile;""];
        for i=numel(q):-1:max(1,numel(q)-11)
            z=jsondecode(q(i));lines(end+1)=string(z.kind)+"   /   "+(z.frame-1)+" min   /   "+extractBetween(string(z.time),12,19);
            if strcmp(z.kind,'ERROR'),lines(end+1)=string(z.data.message);end
        end
        a.readouts(a.shown).Visible='off';a.notes(a.shown).Visible='on';a.notes(a.shown).Value=lines;
    end
    function build(a)
        % Use neutral tones and explicit text for all operating states.
        ink=[0 0 0];paper=[1 1 1];rule=[.75 .75 .75];font='宋体';
        a.UIFigure.Name='城市内涝与人员疏散控制台';a.UIFigure.Color=paper;
        layout=uigridlayout(a.UIFigure,[5 1],'RowHeight',{56,74,35,'1x',38},...
            'RowSpacing',7,'Padding',[12 9 12 8],'BackgroundColor',paper);
        top=uigridlayout(layout,[1 8],'ColumnWidth',{'1x',58,180,74,74,74,74,74},...
            'Padding',[9 9 9 9],'ColumnSpacing',8,'BackgroundColor',paper);
        heading=label(top,'城市内涝与人员疏散控制台',22,ink);heading.FontWeight='bold';
        a.widgets.mode=label(top,'就绪',15,ink);
        a.widgets.clock=label(top,'',16,ink);
        a.widgets.clock.FontName='Times New Roman';
        a.widgets.clock.HorizontalAlignment='center';
        keys=["start","pause","step","reset","logs"];names=["启动","暂停","单步","复位","日志"];
        for k=1:5,a.button(top,keys(k),names(k));end
        kpi=uigridlayout(layout,[1 5],'Padding',[0 0 0 0],'ColumnSpacing',7,'BackgroundColor',paper);
        a.labels=gobjects(1,5);
        names=["面平均雨强","地表最大水深","封闭道路","避难点到达 / 总人口","管网蓄量"];
        units=["mm/h","m","条","人","m³"];
        for i=1:5
            rim=uipanel(kpi,'BorderType','line','HighlightColor',rule,'BackgroundColor',paper);
            b=uigridlayout(rim,[2 2],'RowHeight',{20,'1x'},'ColumnWidth',{'1x',54},...
                'Padding',[10 5 10 5],'RowSpacing',1,'BackgroundColor',paper);
            label(b,names(i),15,ink);
            u=label(b,units(i),14,ink);u.HorizontalAlignment='right';u.FontName='Times New Roman';if ismember(i,[3 4]),u.FontName=font;end
            a.labels(i)=label(b,'',25,ink);a.labels(i).Layout.Column=[1 2];
            a.labels(i).FontWeight='bold';a.labels(i).FontName='Times New Roman';a.labels(i).HorizontalAlignment='right';
        end
        % Use one bank of selectors for the eight stacked panels.
        nav=uigridlayout(layout,[1 8],'Padding',[0 0 0 0],'ColumnSpacing',5,'BackgroundColor',paper);
        slot=uigridlayout(layout,[1 1],'Padding',[0 0 0 0],'BackgroundColor',paper);
        a.Tabs=gobjects(1,8);a.pages=gobjects(1,8);a.axesList=gobjects(1,8);a.notes=gobjects(1,8);a.readouts=gobjects(1,8);
        a.traces=gobjects(1,8);
        names=["总览","场景设置","降雨与洪水","排水管网","人员疏散","智能决策","实验分析","文本生成"];
        tags=["值班记录","参数设定","降雨记录","泵站运行","避难点登记","方案与查询","配对试验","TinyGPT 文本实验室"];
        for i=1:8
            a.Tabs(i)=uibutton(nav,'Text',sprintf('%02d   %s',i,names(i)),...
                'FontName',font,'FontSize',16,'FontWeight','normal','ButtonPushedFcn',@(~,~)a.navigate(i));
            tab=uipanel(slot,'Visible','off','BorderType','none');
            tab.Layout.Row=1;tab.Layout.Column=1;a.pages(i)=tab;
            g=uigridlayout(tab,[1 2],'ColumnWidth',{'1x',366},'Padding',[0 0 0 0],...
                'ColumnSpacing',8,'BackgroundColor',paper);
            holder=uigridlayout(g,[2 1],'RowHeight',{'1x',30},'Padding',[8 6 8 3],...
                'RowSpacing',1,'BackgroundColor',paper);
            canvas=uipanel(holder,'BorderType','none','BackgroundColor',paper);
            a.axesList(i)=uiaxes(canvas,'FontName',font,'Units','normalized','OuterPosition',[0 0 1 1]);
            a.axesList(i).Toolbar.Visible='off';
            captions=["灰框 建筑     绿菱形 避难点     细实线 开放     粗实线 缓行     虚线 限行     红叉 封闭","灰框 建筑     绿菱形 避难点     细实线 开放     粗实线 缓行     虚线 限行     红叉 封闭","灰框为建筑    /    颜色越深，积水越深    /    各时刻共用色标","圆形 雨水口    /    方形 调蓄池    /    三角形 出口    /    箭头 流向","累计到达与当前排队、受阻人数共用人数轴","绿色表示最低可行代价    /    未评分项不参与选择","历史实验    /    30 组配对人口","训练子集与验证集各 64 条    /    固定词表"];
            cap=label(holder,captions(i),14,ink);cap.HorizontalAlignment='center';
            counts=[0 5 0 0 0 7 1 4];
            heights=[{29} repmat({33},1,counts(i)) {'1x'}];
            tracePage=ismember(i,[1 3 4 5]);
            if tracePage,heights=[heights {136}];end
            box=uigridlayout(g,[numel(heights) 1],'RowHeight',heights,'RowSpacing',6,...
                'Padding',[8 7 8 8],'BackgroundColor',paper);
            name=label(box,"  "+tags(i),16,ink);name.FontWeight='bold';name.BackgroundColor=[.94 .94 .94];
            switch i
                case 2
                    a.widgets.rain=uidropdown(box,'Items',{'S01   低强度恒定雨','S02   单峰短时雨','S03   等量双峰雨','S04   移动双雨团','S05   分段长历时雨'},...
                        'ItemsData',{'S01','S02','S03','S04','S05'});
                    a.numeric(box,"pump","泵能力 / %",0,150,100);
                    a.numeric(box,"capacity","道路通行能力 / %",50,150,100);
                    a.numeric(box,"inlet","停用雨水口  0 至 25",0,25,0);
                    a.button(box,"apply","应用并重新初始化");
                case 6
                    a.widgets.question=uieditfield(box,'text','Value','我想知道排队人数','Tooltip','只读查询当前全城到达、排队、受阻、封路或雨强');
                    a.button(box,"ask","TinyGPT 查询当前仿真");
                    a.widgets.plan=uidropdown(box,'Items',{'距离  distance','风险  risk','排队  queue','时间窗  window','渐进  progressive'},...
                        'ItemsData',{'distance','risk','queue','window','progressive'},'Value','risk','ValueChangedFcn',@(~,~)a.act("plan"));
                    g2=pair(box);a.button(g2,"validate","校验方案");a.button(g2,"forecast","预测雨强");
                    g2=pair(box);a.button(g2,"review","人工确认…");a.button(g2,"reject","拒绝方案");
                    a.numeric(box,"percent","假设通行能力 / %",50,150,80);a.button(box,"whatif","重新求解假设情景");
                case 7
                    a.widgets.metric=uidropdown(box,'Items',{'到达人数','平均时间','人均风险'},...
                        'ItemsData',{'arrived','mean_min','risk_pp'},'ValueChangedFcn',@(~,~)a.act("metric"));
                case 8
                    a.widgets.prompt=uieditfield(box,'text','Value','模拟记录：');
                    a.numeric(box,"temp","采样温度",.1,2,.9);a.numeric(box,"seed","随机种子",0,999999,25130);
                    a.button(box,"generate","本地生成");
            end
            % Normal reports use mixed-script text. Long logs remain scrollable.
            report=uigridlayout(box,[1 1],'Padding',[1 1 1 1],'BackgroundColor',[.74 .74 .74]);
            a.notes(i)=uitextarea(report,'Editable','off','FontSize',16,'FontName',font,...
                'FontColor',ink,'BackgroundColor',paper,'Visible','off');
            a.readouts(i)=uilabel(report,'Text','','Interpreter','html','FontName',font,...
                'FontSize',16,'FontColor',ink,'BackgroundColor',paper,'VerticalAlignment','top','WordWrap','on');
            a.readouts(i).Layout.Row=1;a.readouts(i).Layout.Column=1;
            if tracePage
                well=uipanel(box,'BackgroundColor',paper,'BorderType','none');
                a.traces(i)=uiaxes(well,'Units','normalized','OuterPosition',[0 0 1 1],...
                    'BackgroundColor',paper,'FontName',font);
                a.traces(i).Toolbar.Visible='off';
            end
        end
        foot=uigridlayout(layout,[1 3],'ColumnWidth',{255,'1x',158},'Padding',[10 3 4 3],'BackgroundColor',paper);
        label(foot,'教学仿真    /    合成城区与人员',14,ink);
        a.widgets.status=label(foot,'就绪',14,ink);a.button(foot,"export","导出分钟序列");
        for field=["rain","plan","question","prompt","metric"]
            w=a.widgets.(field);w.FontName=font;w.FontSize=16;w.FontColor=ink;w.BackgroundColor=paper;
        end
        a.loadFields();a.navigate(1);
    end
    function button(a,parent,key,name)
        bg=[.97 .97 .97];fg=[0 0 0];
        a.widgets.(key)=uibutton(parent,'Text',name,'FontSize',16,'FontName','宋体',...
            'FontWeight','normal','BackgroundColor',bg,'FontColor',fg,'ButtonPushedFcn',@(~,~)a.act(key));
    end
    function numeric(a,parent,key,name,lo,hi,val)
        g=pair(parent);label(g,name,15,[0 0 0]);
        a.widgets.(key)=uieditfield(g,'numeric','Limits',[lo hi],'Value',val,'FontName','Times New Roman','FontSize',15);
        if key=="seed",a.widgets.(key).ValueDisplayFormat='%.0f';end
    end
end
end
function g=pair(parent)
g=uigridlayout(parent,[1 2],'ColumnWidth',{'1x','1x'},'Padding',[0 0 0 0],'BackgroundColor',parent.BackgroundColor);
end
function l=label(parent,name,sizePt,color)
l=uilabel(parent,'Text',name,'FontName','宋体','FontSize',sizePt,'FontColor',color,'FontWeight','normal');
end

function drawStrip(ax,page,T)
% All strips use completed minutes only, with a fixed two-hour horizon.
cols=[7 0 2 4 8];titles=["入口排队 / 人" "" "面平均雨强 / mm/h" "管网蓄量 / m³" "当前受阻 / 人"];
fg=[0 0 0];y=T(:,cols(page));
cla(ax);plot(ax,T(:,1),y,'Color',fg,'LineWidth',1.7);
hold(ax,'on');plot(ax,T(end,1),y(end),'o','MarkerSize',5,'MarkerFaceColor',fg,'MarkerEdgeColor',fg);hold(ax,'off');
ax.Color=[1 1 1];ax.XColor=fg;ax.YColor=fg;ax.FontSize=12;ax.TickDir='in';
ax.YAxis.Exponent=0;ax.GridAlpha=.22;grid(ax,'on');xlim(ax,[0 120]);ylim(ax,[0 max(1,max(y)*1.16)]);
if max(y)<2,yticks(ax,0:max(1,ceil(max(y))));else,yticks(ax,'auto');end
xticks(ax,0:30:120);xticklabels(ax,{'0','30','60','90','120'});
title(ax,titles(page)+"    横轴：时间 / min",'Color',fg,'FontSize',13,'FontWeight','normal');
manuscriptFonts(ax);
end
