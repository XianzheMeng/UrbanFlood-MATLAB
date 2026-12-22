function drawDecision(src,dest)
%DRAWDECISION Render from one run. The offline control matrix is not GPT data.
if nargin<2,dest=src;end
if ~isfolder(dest),mkdir(dest);end
m=jsondecode(fileread(fullfile(src,'run.json')));cfg=jsondecode(fileread(fullfile(src,'decision.json')));
a=load(fullfile(src,'demo.mat'));C=a.C;r=a.rec;
assert(m.gptSessions==0&&isscalar(unique([r.version])));
ink=[.055 .17 .255];sea=[0 .39 .405];grey=[.31 .40 .46];brick=[.68 .19 .14];
pale=[.91 .96 .955];cream=[.986 .94 .91];lineColor=[.77 .83 .85];
titles=["谁能让仿真向前走一分钟？","逐条核验数值引用","综合代价最低，暴露代价也最低吗？"];
caps=["交互模式须本地人工确认。外部 GPT 未配置。",...
    "单元格为条数。控制样本来自 MATLAB，无法估计 GPT 忠实度。",...
    "同一快照、同一目标函数。空缺表示未进入评分。GPT 未配置。"];
purpose=["展示查询与审批权限","检查证据分类","区分多目标排序和单项最低值"];
fields=["tool / code / proposal","test / verdict","plan / valid / score / mean_s / risk_s / queue_s"];
xaxis=["流程阶段","核验判定","评价指标"];yaxis=["权限层","输入类型","候选方案"];
units=["无","条","无量纲与秒"];status=["GENERATED","PARTIAL","PARTIAL"];
expected=["未经确认不能执行","分类集中在对角线","剔除缺路方案"];
actual=["人工入口与工具白名单分离","控制组分类正确，GPT 未测","风险树综合最优，距离树暴露代价最低"];
source=["demo/schema.json | probes/reviews.jsonl","demo/claims.csv | decision.json","demo/tools.jsonl"];
T=table;
for n=1:3
    id=45+n;
    f=figure('Visible','off','Color','w','Position',[10 10 1280 720],...
        'DefaultAxesFontName','Microsoft YaHei','DefaultTextFontName','Microsoft YaHei','DefaultTextInterpreter','none');
    p=axes(f,'Position',[0 0 1 1],'Visible','off','XLim',[0 1],'YLim',[0 1]);hold(p,'on');
    rectangle(p,'Position',[.002 .003 .996 .994],'EdgeColor','w','LineWidth',.1);
    label(p,.043,.936,string(id),19,sea);label(p,.108,.937,titles(n),18,ink);
    label(p,.96,.935,"S04    /    合成示例数据    /    种子 "+m.seed,10,grey,'right');
    line(p,[.04 .96],[.884 .884],'Color',lineColor);
    label(p,.04,.047,m.run+"    /    MATLAB",9,grey);label(p,.96,.047,caps(n),10,grey,'right');
    switch n
        case 1
            label(p,.05,.81,"工具通道     /     只读快照与假设计算",13,sea);
            steps=["用户请求","输入校验","MATLAB 计算","结构化返回","解释与引用"];
            desc=["问题与状态版本","白名单与参数","查询、推演、校验","结果、单位、编号","规则或可选 GPT"];
            for j=1:5
                x=.05+.185*(j-1);
                block(p,x,.555,.162,.171,pale);
                label(p,x+.081,.665,steps(j),13,ink,'center');label(p,x+.081,.603,desc(j),10,grey,'center');
                if j<5,arrow(p,x+.163,.64,x+.183);end
            end
            line(p,[.05 .95],[.484 .484],'LineStyle','--','Color',lineColor,'LineWidth',1.4);
            label(p,.05,.425,"本地控制通道     /     仅传递校验通过的候选编号",13,ink);
            more=["人工审批","复核与防重放","仿真控制器"];detail=["确认或拒绝","核对方案和版本","独立运行 60 秒"];
            for j=1:3
                x=.05+.205*(j-1);block(p,x,.19,.177,.155,[.927 .945 .968]);
                label(p,x+.0885,.29,more(j),13,ink,'center');label(p,x+.0885,.23,detail(j),10,grey,'center');
                if j<3,arrow(p,x+.179,.268,x+.203);end
            end
            block(p,.679,.19,.271,.155,cream);
            label(p,.814,.29,"GPT 无写入权限",13,brick,'center');label(p,.814,.23,"不能改路、开泵、移动人员或审批",10,brick,'center');
        case 2
            label(p,.05,.803,"MATLAB 对照试验    /    "+height(C)+" 条",14,sea);
            label(p,.95,.803,"本地工具协议",11,grey,'right');
            x=.235:.14:.515;y=.59:-.15:.29;
            cols=["一致","不一致","无证据"];rows=["原始数值","数值加一","未知请求"];
            tests=["original","offset","unknown"];outcomes=["MATCH","MISMATCH","NO_EVIDENCE"];
            for j=1:3
                label(p,x(j),.713,cols(j),11,grey,'center');label(p,.142,y(j),rows(j),12,ink,'right');
                for h=1:3
                    v=nnz(C.test==tests(j)&C.verdict==outcomes(h));
                    bg=[.949 .961 .967];fg=grey;if v>0,bg=sea;fg=[1 1 1];end
                    block(p,x(h)-.067,y(j)-.07,.134,.14,bg);
                    label(p,x(h),y(j),string(v),18,fg,'center');
                end
            end
            block(p,.637,.22,.315,.44,cream);
            label(p,.665,.585,"外部 GPT    /    未配置",14,brick);
            label(p,.665,.485,"0 份回复",20,ink);label(p,.665,.39,"无可统计的数值陈述",12,ink);
            label(p,.665,.302,"忠实度未估计",12,brick);
            label(p,.05,.135,"连续量按预设容差核验，人数精确匹配。量纲或场景类别错误计入不一致。",11,grey);
        case 3
            v=r([r.tool]=="compareEvacuationPlans");
            label(p,.05,.81,"第 "+r(1).data.time_s/60+" 分钟    /    五类候选的模型预测",13,sea);
            label(p,.95,.81,"各列数值越低越好    /    绿色标出列最小值",11,grey,'right');
            names=["距离","风险","排队","时间窗","渐进"];x=[.102 .269 .435 .58 .73 .88];
            key=["score","mean_s","risk_s","queue_s"];
            heads=["候选","校验","综合代价","平均时间 / s","暴露代价 / s","等待时间 / s"];
            for j=1:6,label(p,x(j),.709,heads(j),11,grey,'center');end
            val=nan(5,4);
            for i=1:5
                if v(i).data.valid
                    for j=1:4,val(i,j)=v(i).data.(key(j));end
                end
            end
            assert(all(isfinite(val(1:4,:)),'all')&&v(5).data.reason=="missing_route"&&val(2,1)==min(val(:,1)));
            for i=1:5
                y=.612-(i-1)*.095;line(p,[.05 .95],y+[.047 .047],'Color',lineColor);
                label(p,x(1),y,names(i),12,ink,'center');
                if v(i).data.valid
                    label(p,x(2),y,"可行",11,sea,'center');
                    for j=1:4
                        col=ink;if val(i,j)==min(val(:,j)),col=sea;block(p,x(j+2)-.061,y-.034,.122,.068,pale);end
                        fmt="%.1f";if j==1,fmt="%.4f";end
                        label(p,x(j+2),y,compose(fmt,val(i,j)),12,col,'center');
                    end
                else
                    label(p,x(2),y,"缺少路线",11,brick,'center');
                    for j=3:6,label(p,x(j),y,"—",11,grey,'center');end
                end
            end
            block(p,.05,.107,.9,.075,pale);
            label(p,.066,.145,"规则解读    /    风险方案的综合代价最低。距离方案的暴露代价更低，排队与时间窗方案的等待更短。",11,sea);
    end
    drawnow;base="F"+id;
    exportgraphics(f,fullfile(dest,base+".png"),'Resolution',240);
    exportgraphics(f,fullfile(dest,base+".pdf"),'ContentType','vector');delete(f);
    prefix="reports/phase10/"+m.run+"/";
    row=table(id,titles(n),string(m.run),prefix+replace(source(n)+" | demo.mat"," | "," | "+prefix),...
        prefix+base+".png",prefix+base+".pdf",string(datetime('now','Format','yyyy-MM-dd HH:mm:ss')),...
        "S04 / 24107 / MATLAB / no GPT",string(m.configHash),"drawDecision",caps(n),status(n),...
        purpose(n),fields(n),"decisionDemo",xaxis(n),yaxis(n),units(n),"无","图内直标",expected(n),actual(n),...
        "版本一致，拒绝项不填零","同一次运行",...
        'VariableNames',{'figure_id','title','source_run_id','data_file','image_file','vector_file','generation_time',...
        'notes','config_hash','plot_function','caption','status','purpose','fields','module','x','y','unit','colorbar',...
        'legend','expected','observed','check','sample'});
    T=[T;row]; %#ok<AGROW>
end
writetable(T,fullfile(dest,'figure_manifest.csv'));
end
function label(p,x,y,s,n,col,align)
if nargin<7,align='left';end
v=text(p,x,y,s,'FontSize',n,'Color',col,'HorizontalAlignment',align);
if n>12,v.FontWeight='bold';end
end
function block(p,x,y,w,h,c)
rectangle(p,'Position',[x y w h],'FaceColor',c,'EdgeColor','none');
end
function arrow(p,x,y,z)
line(p,[x z],[y y],'Color',[.2 .4 .45],'LineWidth',1.25);
patch(p,[z-.006 z z-.006],[y-.008 y y+.008],[.2 .4 .45],'EdgeColor','none');
end


