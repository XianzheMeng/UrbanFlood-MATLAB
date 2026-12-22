function drawMPC(src,dest)
%DRAWMPC Regenerate the route comparison and figures 37--45 from frozen records.
if nargin<2,dest=src;end
if ~isfolder(dest),mkdir(dest);end
m=jsondecode(fileread(fullfile(src,'run.json')));
a=load(fullfile(src,'main.mat'),'G','L','c','o');L=a.L;G=a.G;
s=load(fullfile(src,'study.mat'),'U');U=s.U;
T=readtable(fullfile(src,'trace.csv'),'TextType','string');
Y=readtable(fullfile(src,'paired.csv'),'TextType','string');
P=readtable(fullfile(src,'paths.csv'),'TextType','string');
B=readtable(fullfile(src,'stress.csv'),'TextType','string');
N=sum(L.mpc.mass(:,1));idx=[1 4 2 5 3];u=U(idx,:);
names=["固定","距离","风险","贪心","MPC"];
ink=[.06 .17 .26];grey=[.30 .40 .47];sea=[0 .43 .45];red=[.74 .14 .22];
blue=[.24 .34 .69];gold=[.80 .38 .06];pal=[grey;gold;blue;.6 .23 .43;sea];
titles=["同一快照下的三条路线","未到达者计至截止时刻","五种策略的四项代价",...
    "未来十分钟有多少人仍在疏散？","遗传算法离精确解有多远？","每分钟决策需要多久？",...
    "硬约束拦下了哪些方案？","一次只改变一个输入","总耗时与累计暴露的非支配解","分别关闭三个决策组件"];
caps=["按快照估算行走与等待，风险成本用等效秒表示","箱体为四分位区间，须线为样本范围，散点为全部配对试验",...
    "各指标除以该列最大值，越靠中心代价越低","误差只比较完整窗口，末九次只展示预测",...
    "冻结候选日志上的离线序列搜索，阴影为第 5 至 95 百分位","同一台机器上计时，首轮单列，统计量由后续 119 次计算",...
    "每种策略各尝试 120 次。每个决策周期只执行一项通过校验的方案",...
    "人口减少时保持原有道路和避难点容量，其他试验固定人口",...
    "同场景、同人群、同时间步。重叠散点保留在原始表中","相对完整 MPC 的差值，正数表示该指标上升"];
files=["paths.csv | main.mat","paired.csv","study.mat","trace.csv","main.mat","trace.csv","main.mat","stress.csv | study.mat","study.mat","study.mat"];
M=table; ids=[28 37:45];
for g=1:numel(ids)
    id=ids(g);seed=string(m.seed);
    if id==37,seed="24108–24137";elseif id==40,seed="24108–24117";end
    f=figure('Visible','off','Color','w','Position',[10 10 1280 720],...
        'DefaultAxesFontName','Microsoft YaHei','DefaultTextFontName','Microsoft YaHei',...
        'DefaultTextInterpreter','none','DefaultAxesFontSize',11);
    p=axes(f,'Position',[0 0 1 1],'Visible','off','XLim',[0 1],'YLim',[0 1]);hold(p,'on');
    rectangle(p,'Position',[.002 .003 .996 .994],'EdgeColor','w','LineWidth',.1);
    txt(p,.04,.942,string(id),20,sea);txt(p,.107,.942,titles(g),18,ink);
    txt(p,.96,.94,"S04   /   合成示例数据   /   种子 "+seed,10,grey,'right');
    line(p,[.04 .96],[.89 .89],'Color',[.74 .82 .85]);
    txt(p,.04,.04,m.run+"    /    MATLAB",9,grey);txt(p,.96,.04,caps(g),10,grey,'right');
    switch id
        case 28
            ax=panel(f,[.08 .21 .455 .54],'东向 (m)','北向 (m)');
            axis(ax,'equal');xlim(ax,[0 1000]);ylim(ax,[0 550]);
            plot(ax,reshape(L.xy(L.ends',1),2,[]),reshape(L.xy(L.ends',2),2,[]),'Color',[.8 .85 .87]);
            color=[gold;blue;[.12 .66 .59]];style=["-","-","--"];lw=[3 7 4];
            labels=["距离最短","动态风险","MPC"];
            for i=1:3
                v=sscanf(erase(P.nodes(i),["[","]"]),'%d');
                plot(ax,L.xy(v,1),L.xy(v,2),style(i),'Color',color(i,:),'LineWidth',lw(i));
                y=.69-.14*(i-1);txt(p,.58,y,labels(i),12,color(i,:));
                txt(p,.946,y,sprintf('%d m      %.2f min      %.0f s',P.length_m(i),P.walk_min(i)+P.wait_min(i),P.risk_s(i)),11,ink,'right');
            end
            v=v([1 end]);scatter(ax,L.xy(v,1),L.xy(v,2),70,ink,'filled');
            text(ax,L.xy(v,1)-[0;55],L.xy(v,2)+45,["起点";"S3"],'HorizontalAlignment','center');
            txt(p,.08,.809,'第 28 分钟   /   编号 5017   /   节点 12 至 21',12,ink);
            txt(p,.945,.811,'长度            含排队耗时         风险成本',10,grey,'right');
            txt(p,.58,.252,'三条路径均通过当前约束检查。',11,ink);
            txt(p,.58,.186,'MPC 与动态风险路线重合，以虚线叠加。',10,grey);
        case 37
            ax=panel(f,[.102 .205 .59 .566],'路线与分配策略','累计耗时 (千人·分钟)');
            for i=1:5
                z=Y.total_person_min(Y.arm==u.arm(i))/1000;assert(numel(z)==30);
                boxpoints(ax,i,z,pal(i,:));
                y=.70-.092*(i-1);txt(p,.75,y,names(i),11,pal(i,:));txt(p,.94,y,sprintf('%.1f',mean(z)),12,ink,'right');
            end
            xlim(ax,[.45 5.55]);xticks(ax,1:5);xticklabels(ax,names);
            txt(p,.10,.83,'同一组内使用相同人员    /    每种策略 30 次    /    失败运行 0 次',11,ink);
            txt(p,.94,.788,'均值（千人·分钟）',10,grey,'right');
            txt(p,.74,.18,'截尾时间为警报后 110 分钟',10,grey);
        case 38
            raw=[u.person_min/1000,u.risk_min/N,u.road_km,u.loadSD*100];
            ax=axes(f,'Position',[.045 .135 .402 .685],'Visible','off');hold(ax,'on');axis(ax,'equal');
            xlim(ax,[-1.52 1.52]);ylim(ax,[-1.36 1.36]);theta=pi/2-(0:4)*pi/2;
            for rr=.25:.25:1,plot(ax,rr*cos(theta),rr*sin(theta),'Color',[.78 .84 .86]);end
            lab=["总耗时","暴露","路程","负载差"];
            for i=1:4
                text(ax,1.2*cos(theta(i)),1.2*sin(theta(i)),lab(i),'HorizontalAlignment','center','FontSize',11);
                txt(p,.515+.105*i,.735,lab(i),10,grey,'right');
            end
            for i=[1 2 4 3 5]
                z=raw(i,:)./max(raw,[],1);z=z([1:4 1]);
                plot(ax,z.*cos(theta),z.*sin(theta),'-o','LineWidth',1.6,'Color',pal(i,:),'MarkerSize',4);
                y=.735-.085*i;txt(p,.454,y,names(i),11,pal(i,:));
                for j=1:4
                    txt(p,.515+.105*j,y,sprintf('%.2f',raw(i,j)),11,ink,'right');
                end
            end
            txt(p,.455,.81,'主试验原始指标',13,ink);
            txt(p,.455,.214,'总耗时为千人·分钟，暴露为人均加权分钟。',10,grey);
            txt(p,.455,.154,'路程为人·千米，负载差为占用率标准差（百分点）。',10,grey);
        case 39
            ax=panel(f,[.103 .515 .815 .26],'','千人·分钟');
            plot(ax,T.start_min,T.forecast_person_min/1000,'--','LineWidth',2,'Color',gold);
            plot(ax,T.start_min,T.actual_person_min/1000,'LineWidth',2,'Color',sea);
            xlim(ax,[0 120]);xticklabels(ax,{});legend(ax,{'预测','实际执行'},'Box','off','Location','northeast');
            ax=panel(f,[.103 .19 .815 .21],'决策起点 (min)','误差 (千人·分钟)');
            bar(ax,T.start_min,T.error_person_min/1000,1,'FaceColor',blue,'EdgeColor','none');xlim(ax,[0 120]);
            txt(p,.10,.828,'未到达人数的时间积分    /    下图为预测减实际    /    完整窗口 111 个',11,ink);
        case 40
            ax=panel(f,[.10 .197 .568 .57],'迭代代数','目标函数值（无量纲）');
            series={G.mean,G.best};cl=[gold;sea];labels=["种群均值","当代最优"];
            for i=1:2
                z=series{i};x=1:size(z,1);q=quantile(z,[.05 .95],2);
                patch(ax,[x fliplr(x)],[q(:,1);flipud(q(:,2))]',.78+.22*cl(i,:),'EdgeColor','none');
                plot(ax,x,mean(z,2),'LineWidth',2,'Color',cl(i,:));txt(p,.725,.76-.087*i,labels(i),12,cl(i,:));
            end
            yline(ax,G.optimum,'--','Color',ink);xlim(ax,[1 numel(x)]);
            txt(p,.725,.453,sprintf('精确下界   %.3f',G.optimum),12,ink);
            txt(p,.725,.352,sprintf('末代最优均值   %.3f',mean(G.best(end,:))),11,ink);
            txt(p,.725,.247,sprintf('平均差距   %.3f%%',100*(mean(G.best(end,:))/G.optimum-1)),11,grey);
            txt(p,.10,.828,'10 个独立种子    /    每代 48 个体    /    目标越低越好',11,ink);
        case 41
            ax=panel(f,[.095 .194 .586 .59],'决策起点 (min)','单次求解时间 (ms)');
            plot(ax,T.start_min,T.solver_ms,'-','Color',[.76 .82 .85]);
            scatter(ax,T.start_min(2:end),T.solver_ms(2:end),19,sea,'filled');
            scatter(ax,0,T.solver_ms(1),65,gold,'filled');xlim(ax,[-2 120]);
            q=T.solver_ms(2:end);data=[T.solver_ms(1) mean(q) median(q) quantile(q,.95)];
            yline(ax,data(end),'--','Color',grey);
            labels=["首轮","均值","中位数","P95"];
            for i=1:4
                y=.821-.107*i;txt(p,.731,y,labels(i),12,grey);txt(p,.945,y,sprintf('%.2f ms',data(i)),12,ink,'right');
            end
            txt(p,.73,.271,'Intel Core i7-14650HX',11,ink);txt(p,.73,.184,'含路径生成、校验与滚动预测',10,grey);
        case 42
            ax=panel(f,[.132 .206 .526 .565],'通过比例 (%)','');labels=["距离","风险","排队","时间窗","逐分钟"];
            valid=sum(L.mpc.valid,1);n=size(L.mpc.valid,1);
            barh(ax,1:5,100*valid/n,.51,'FaceColor',sea);set(ax,'YDir','reverse','YTick',1:5,'YTickLabel',labels,'YLim',[.5 5.5],'XLim',[0 100]);
            for i=1:5
                y=.771-.113*(i-.5);txt(p,.735,y,sprintf('%d / %d',valid(i),n),12,ink);
                txt(p,.936,y,sprintf('%.1f%%',100*valid(i)/n),12,sea,'right');
            end
            txt(p,.108,.826,sprintf('全部 %d 项    /    通过 %d 项    /    拒绝 %d 项    /    执行违规 0 项',numel(L.mpc.valid),sum(valid),numel(L.mpc.valid)-sum(valid)),12,ink);
        case 43
            labels=["雨量 −20%","雨量 +20%","泵排 −75%","人口 −20%","准入 −20%","准入 +20%","基准"];
            r=[B.unfinished./B.N;U.unfinished([16 17 3])/N]*100;
            t=[B.risk_min./B.N;U.risk_min([16 17 3])/N];
            for j=1:2
                v=r;lab="未到达比例 (%)";if j==2,v=t;lab="人均暴露 (加权分钟)";end
                ax=panel(f,[.15+.444*(j-1) .193 .349 .59],lab,'');
                barh(ax,1:7,v,.53,'FaceColor',pal(2+j,:));set(ax,'YDir','reverse','YLim',[.5 7.5],'YTick',1:7);
                xlim(ax,[0 1.24*max(v)]);xline(ax,v(end),':','Color',grey);
                if j==1,yticklabels(ax,labels);else,yticklabels(ax,{});end
                for i=1:7,text(ax,v(i)+max(v)*.03,i,sprintf('%.2f',v(i)),'Color',ink,'FontSize',10);end
            end
            txt(p,.15,.824,'虚线标出主试验基准    /    同一人员种子    /    单因素对照',11,ink);
        case 44
            ax=panel(f,[.104 .208 .553 .54],'截尾总耗时 (千人·分钟)','累计暴露 (千加权分钟)');
            use=U.sameInputs;xx=U.person_min/1000;yy=U.risk_min/1000;
            scatter(ax,xx(use),yy(use),58,grey,'filled');
            scatter(ax,xx(3),yy(3),105,blue,'o','LineWidth',1.8);
            scatter(ax,xx(U.front),yy(U.front),127,sea,'d','filled');
            xlim(ax,[min(xx(use))-3 max(xx(use))+3]);ylim(ax,[min(yy(use))-3 max(yy(use))+3]);
            txt(p,.10,.822,sprintf('符合比较条件的策略 %d 项    /    非支配解 %d 项    /    左下方向更优',nnz(use),nnz(U.front)),11,ink);
            txt(p,.708,.716,'青色菱形    时间窗',12,sea);txt(p,.708,.624,'蓝色圆环    MPC',12,blue);
            txt(p,.708,.532,'灰色圆点    其他策略',11,grey);
            txt(p,.708,.353,'仅对图中两个目标筛选。',10,grey);
            txt(p,.708,.274,'截止到达人数另见主表。',10,grey);
        case 45
            labels=["完整 MPC","去风险项","去排队项","冻结首帧"];v=U([3 8 9 7],:);
            cols=[v.person_min v.risk_min v.waiting_min];z=100*(cols./cols(1,:)-1);
            heads=["总耗时 (%)","累计暴露 (%)","排队耗时 (%)"];
            for j=1:3
                pos=.128+(j-1)*.29;ax=panel(f,[pos .225 .228 .485],heads(j),'');
                barh(ax,1:4,z(:,j),.41,'FaceColor',pal(j+2,:));xline(ax,0,'Color',ink);
                lim=max(abs(z(:,j)));xlim(ax,[-.26*lim 1.42*lim]);
                set(ax,'YDir','reverse','YTick',1:4,'YLim',[.5 4.5]);
                if j==1,yticklabels(ax,labels);else,yticklabels(ax,{});end
                for i=1:4
                    text(ax,max(0,z(i,j))+.04*lim,i,sprintf('%+.2f',z(i,j)),'FontSize',10,'Color',ink);
                end
            end
            txt(p,.128,.81,'同一批人员和名额    /    冻结首帧仍执行封路准入检查    /    各图横轴范围不同',11,ink);
    end
    base="F"+id;drawnow;
    exportgraphics(f,fullfile(dest,base+".png"),'Resolution',240);
    exportgraphics(f,fullfile(dest,base+".pdf"),'ContentType','vector');delete(f);
    prefix="reports/phase9/"+m.run+"/";
    row=table(id,titles(g),string(m.run),prefix+replace(files(g)," | "," | "+prefix),...
        prefix+base+".png",prefix+base+".pdf",string(datetime('now','Format','yyyy-MM-dd HH:mm:ss')),...
        "S04 / 合成示例数据 / 种子 "+seed,string(m.configHash),"drawMPC",caps(g),"GENERATED",...
        'VariableNames',{'figure_id','title','source_run_id','data_file','image_file','vector_file','generation_time',...
        'notes','config_hash','plot_function','caption','status'});
    M=[M;row]; %#ok<AGROW>
end
writetable(M,fullfile(dest,'figure_manifest.csv'));
end
function ax=panel(f,pos,x,y)
ax=axes(f,'Position',pos,'FontSize',11,'YGrid','on','GridAlpha',.13,'TickDir','out');
hold(ax,'on');xlabel(ax,x);ylabel(ax,y);ax.YAxis.Exponent=0;
end
function txt(p,x,y,s,n,col,align)
if nargin<7,align='left';end
v=text(p,x,y,s,'FontSize',n,'Color',col,'HorizontalAlignment',align);
if n>12,v.FontWeight='bold';end
end
function boxpoints(a,i,z,col)
q=quantile(z,[.25 .5 .75]);plot(a,[i i],[min(z) max(z)],'Color',col);
rectangle(a,'Position',[i-.215 q(1) .43 q(3)-q(1)],'FaceColor',.83+.17*col,'EdgeColor',col);
plot(a,i+[-.215 .215],[q(2) q(2)],'Color',col,'LineWidth',2);
scatter(a,i+.165*sin((1:numel(z))'*2.4),z,13,col,'filled');
end


