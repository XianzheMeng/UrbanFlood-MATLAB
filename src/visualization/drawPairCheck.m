function drawPairCheck(src,dest)
%DRAWPAIRCHECK Show water-depth checks and paired differences without dual axes.
m=jsondecode(fileread(fullfile(src,'run.json')));
plan=jsondecode(fileread(fullfile(dest,'plan.json')));
assert(strcmp(plan.parent,m.run));
D=readtable(fullfile(src,'benchmark.csv'),'TextType','string');
S=readtable(fullfile(dest,'observations.csv'));
a=S(S.dynamic==1,:); b=S(S.dynamic==0,:);assert(isequal(a.seed,b.seed));
A=load(fullfile(src,'people.mat'),'c'); c=A.c;
ink=[.06 .17 .26]; grey=[.32 .4 .5]; sea=[0 .43 .45]; gold=[.83 .42 .09];
f=figure('Visible','off','Color','w','Position',[10 10 1280 680],...
    'DefaultAxesFontName','Microsoft YaHei','DefaultTextFontName','Microsoft YaHei',...
    'DefaultTextInterpreter','none','DefaultAxesFontSize',11);
p=axes(f,'Position',[0 0 1 1],'Visible','off','XLim',[0 1],'YLim',[0 1]);hold(p,'on');
rectangle(p,'Position',[.002 .003 .996 .994],'EdgeColor','w','LineWidth',.1);
text(p,.04,.942,'P1    步速实验对照与配对仿真','FontSize',18,'FontWeight','bold','Color',ink);
text(p,.96,.94,"S04   /   合成示例数据",'HorizontalAlignment','right','Color',grey);
line(p,[.04 .96],[.89 .89],'Color',[.74 .82 .85]);
text(p,.092,.819,'水槽数据    /    四档拟合，三档留出','FontSize',12,'Color',ink);
ax=axes(f,'Position',[.09 .225 .348 .512],'TickDir','out','YGrid','on');hold(ax,'on');
x=linspace(0,c.fit.limit_m,200);
plot(ax,x,c.reference_mps./(1+c.fit.b*x.^c.fit.p),'Color',sea,'LineWidth',2);
sel=D.subset=="fit";
scatter(ax,D.depth_m(sel),D.mean_mps(sel),64,sea,'o','filled');
scatter(ax,D.depth_m(~sel),D.mean_mps(~sel),78,gold,'d','LineWidth',1.8);
xlim(ax,[0 .73]);ylim(ax,[0 1.32]);xlabel(ax,'水深 (m)');ylabel(ax,'步行速度 (m/s)');
legend(ax,{'单调拟合','拟合点','留出点'},'Location','southwest','Box','off');
text(p,.56,.819,'动态减固定    /    每点表示一组人员样本','FontSize',12,'Color',ink);
ax=axes(f,'Position',[.56 .225 .38 .512],'TickDir','out','YGrid','on');hold(ax,'on');
delta=a.arrived-b.arrived; d=(a.risk_min-b.risk_min)./a.population;
scatter(ax,delta,d,48,sea,'filled');xline(ax,0,'--','Color',grey);
xlim(ax,[min([delta;0])-6 max([delta;0])+6]);ylim(ax,[min([d;0])-.25 max([d;0])+.15]);
yline(ax,0,'--','Color',grey);
scatter(ax,mean(delta),mean(d),116,gold,'d','LineWidth',2);
xlabel(ax,'到达人数差 (人)');ylabel(ax,'人均风险差 (加权分钟)');
lg=legend(ax,{'配对差','人数持平','风险持平','平均差'},'Box','off','Color','w');lg.Units='normalized';lg.Position(1:2)=[.60 .49];
text(p,.04,.054,'水槽数据来自 Li 等，表 1。步速拟合不代表真实人群安全界限。','FontSize',10,'Color',grey);
text(p,.96,.054,sprintf('人员种子 %d–%d   /   MATLAB',min(a.seed),max(a.seed)),...
    'HorizontalAlignment','right','FontSize',10,'Color',grey);
exportgraphics(f,fullfile(dest,'P1.pdf'),'ContentType','vector');
exportgraphics(f,fullfile(dest,'P1.png'),'Resolution',240);delete(f);
end


