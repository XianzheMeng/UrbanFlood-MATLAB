function drawMicroCheck(src,dest)
%DRAWMICROCHECK Supplemental panel for the same simulation, all complete windows.
if nargin<2,dest=src;end
if ~isfolder(dest),mkdir(dest);end
m=jsondecode(fileread(fullfile(src,'run.json')));T=readtable(fullfile(src,'windows.csv'));
assert(isequal(T.minute,(0:110)'));
ink=[.055 .17 .255];sea=[0 .4 .42];red=[.76 .28 .11];grey=[.30 .4 .47];
f=figure('Visible','off','Color','w','Position',[10 10 1280 720],...
    'DefaultAxesFontName','Microsoft YaHei','DefaultTextFontName','Microsoft YaHei','DefaultTextInterpreter','none');
p=axes(f,'Position',[0 0 1 1],'Visible','off','XLim',[0 1],'YLim',[0 1]);hold(p,'on');
rectangle(p,'Position',[.002 .003 .996 .994],'EdgeColor','w','LineWidth',.1);
text(p,.04,.94,"48b    /    未来十分钟，预计新增多少人到达？",'Color',ink,'FontWeight','bold','FontSize',18);
text(p,.96,.94,"S04    /    合成示例数据    /    种子 24107",'Color',grey,'HorizontalAlignment','right','FontSize',10);
line(p,[.04 .96],[.89 .89],'Color',[.74 .82 .85]);
text(p,.04,.04,m.run+"    /    MATLAB",'Color',grey,'FontSize',9);
text(p,.96,.04,"误差为预测值减去仿真值。逐人推演与参考仿真共享运动模型。",'Color',grey,'FontSize',10,'HorizontalAlignment','right');
left=[.09 .57];names=["分组预测","逐人预测"];
for i=1:2
    a=axes(f,'Position',[left(i) .21 .375 .555],'FontSize',11,'TickDir','out','YGrid','on','GridAlpha',.14);hold(a,'on');
    y=T.groupError;col=red;if i==2,y=T.microError;col=sea;end
    yline(a,0,'-','Color',ink);
    plot(a,T.minute,y,'Color',col,'LineWidth',1.8);scatter(a,T.minute(1:10:end),y(1:10:end),29,col,'filled');
    xlim(a,[-2 112]);ylim(a,[-2600 400]);xticks(a,0:20:110);yticks(a,-2500:500:0);
    xlabel(a,'预测起点 / min');ylabel(a,'新增到达人数误差 / 人');a.YAxis.Exponent=0;
    title(a,names(i)+"     MAE "+compose("%.2f",mean(abs(y)))+" 人",'Color',col,'FontSize',14);
    [~,j]=max(abs(y));text(a,T.minute(j)+3,y(j)-sign(y(j))*230,compose("%+d 人",y(j)),'Color',col,'FontSize',11);
end
text(p,.5,.102,"曲线覆盖 111 个滚动窗口    /    实心点为每隔 10 分钟抽取的 12 个不重叠窗口",'HorizontalAlignment','center','FontSize',11,'Color',grey);
exportgraphics(f,fullfile(dest,'F48b.png'),'Resolution',240);exportgraphics(f,fullfile(dest,'F48b.pdf'),'ContentType','vector');delete(f);
prefix="reports/phase10/"+m.run+"/";
T=table("48b","十分钟新增到达人数误差",string(m.run),prefix+"windows.csv",prefix+"F48b.png",prefix+"F48b.pdf",...
    string(datetime('now','Format','yyyy-MM-dd HH:mm:ss')),"S04 / 24107 / v0.11.1",string(m.configHash),"drawMicroCheck",...
    "预测减仿真，圆点为不重叠窗口","GENERATED","检验人数偏差","minute groupError microError","decision_micro",...
    "起点 min","误差 人","人","无","面板直标","减小偏差","逐人预测误差较小","同范围，不截断","111 完整窗口",...
    'VariableNames',{'figure_id','title','source_run_id','data_file','image_file','vector_file','generation_time',...
    'notes','config_hash','plot_function','caption','status','purpose','fields','module','x','y','unit','colorbar',...
    'legend','expected','observed','check','sample'});
writetable(T,fullfile(dest,'figure_manifest.csv'));
end

