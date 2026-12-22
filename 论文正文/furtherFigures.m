function furtherFigures
%FURTHERFIGURES Figures for the archived experiments, trained network and query tests.
oldFigurePath=path; fontPathGuard=onCleanup(@()path(oldFigurePath));
addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))),'src','visualization'));
here=fileparts(mfilename('fullpath'));root=fileparts(here);out=fullfile(here,'插图');
d=@(x)fullfile(root,'reports',x);
rd=@(folder,n)readtable(fullfile(folder,n+".csv"),'TextType','string','Encoding','UTF-8');
p=fullfile(root,'paper','data');tiny=d('phase11/T11_20261218_161450_840');
ink=[.15 .21 .25];sea=[.09 .39 .37];clay=[.70 .30 .16];blue=[.20 .36 .59];grey=[.57 .62 .62];cc=[sea;clay;blue;grey]; 
C=d('phase1/C01_20261217_170419_265');H=d('phase3/H03_20261217_195727_903');
G=d('phase4/W04_20261217_203354_722');J=d('phase5/D05_20261218_082356_702');
R=d('phase6/R06_20261218_093051_155');P=d('phase7/A07_20261218_103155_998');
S=d('phase9/M09_20261218_143221_262');B=d('phase12/E12_20261218_203201');
f=[];t=[];x=rd(C,"shelters");m=rd(C,"sensitivity");
make(350);a=panel("a   就近需求与名额（人）");w=bar(a,[x.nearestDemand x.capacity],'grouped');w(1).FaceColor=clay;w(2).FaceColor=sea;
xticks(a,1:4);xticklabels(a,"S"+(1:4));legend(a,{'就近需求','名额'},'Location','northeast','Box','off');ylim(a,[0 6200]);
a=panel("b   全员最小服务半径（m）");curve(a,m.shift_S2_to_S1,m.radius_m,1,'-o');ylim(a,[890 930]);xlabel(a,'从 S2 转到 S1 的名额（人）');finish('beds')
make(365);a=panel("a   五种雨型的积水面积（ha）");hold(a,'on');cuts=[1 2 3 4 5];pal=[.5 .55 .58;blue;.62 .42 .18;sea;clay];
for i=cuts
    X=rd(p,"H"+i);plot(a,X.minute,X.wet_m2/1e4,'LineWidth',2,'Color',pal(i,:));
end
xlabel(a,'时间（min）');legend(a,"S0"+cuts,'Orientation','horizontal','Location','northoutside','Box','off','FontSize',11);xlim(a,[0 120])
a=panel("b   第 45 分钟的累计到达（人）");n=[2 3 4 1 5];v=zeros(1,5);
for i=1:5,X=rd(B,"case"+n(i));v(i)=X.arrived(46);end
w=bar(a,v,.55,'FaceColor','flat');w.CData=pal;xticks(a,1:5);xticklabels(a,"S0"+cuts);ylim(a,[0 12500]);text(a,1:5,v+580,string(v),'HorizontalAlignment','center','FontSize',12)
finish('storms')
make(370);a=panel("a   地表外排累计量（m³）");
k=0;for variant=["gateLow","S04","gateHigh"]
    k=k+1;X=rd(H,variant+"_ledger");curve(a,X.time_s/60,X.out_m3,k,'-');
end
xlabel(a,'时间（min）');legend(a,{'0.625 m/s','1.25 m/s','2.50 m/s'},'Box','off','Location','northwest','FontSize',11)
a=panel("b   两种网格判定不同的格数");M=rd(G,"spatial_check");
curve(a,M.time_s/60,M.over1cmCells,1,'-');curve(a,M.time_s/60,M.thresholdDisagreements,2,'-');
xlabel(a,'时间（min）');legend(a,{'水深差超过 1 cm','5 cm 积水判据不同'},'Location','northwest','Box','off','FontSize',11)
finish('grids')
make(360);u=rd(J,"base_ledger");a=panel("a   基准工况的累计水量（m³）");
curve(a,u.time_s/60,cumsum(u.capture_m3),1,'-');curve(a,u.time_s/60,cumsum(u.pump_m3),2,'-');xlabel(a,'时间（min）');legend(a,{'进入管网','泵出城区'},'Box','off','Location','northwest')
a=panel("b   管网净留存（m³）");k=0;
for name=["base","pumpLow","inletFail"]
 k=k+1;u=rd(J,name+"_ledger");curve(a,u.time_s/60,cumsum(u.capture_m3-u.pump_m3-u.return_m3),k,'-');
end
xlabel(a,'时间（min）');legend(a,{'基准','四分之一泵力','五口停用'},'Box','off','FontSize',11,'Location','northwest')
finish('pump')
make(355);X=rd(R,"timeline");a=panel("a   全网受限长度（km）");
curve(a,X.minute,X.SLOW_km,3,'-');curve(a,X.minute,X.RESTRICTED_km,1,'-');curve(a,X.minute,X.CLOSED_km,2,'-');
xlabel(a,'时间（min）');legend(a,{'减速','限行','封闭'},'Location','northwest','Box','off','FontSize',11)
a=panel("b   29 号路单独加载（人）");X=rd(R,"probe");t=(0:120)';
curve(a,t,[0;cumsum(X.in)],1,'-');curve(a,t,[0;cumsum(X.out)],3,'-');curve(a,t,[0;X.waitingEnd],2,'-');
legend(a,{'累计请求','累计准入','等候人数'},'Location','northwest','Box','off','FontSize',11);xlabel(a,'时间（min）');finish('bottleneck')
make(382);a=panel("a   第 28 分钟的三条候选路");n=rd(C,"nodes");roads=rd(C,"roads");ij=[roads.fromNode roads.toNode]';
plot(a,n.x_m(ij),n.y_m(ij),'Color',[.83 .86 .85],'LineWidth',1.3);hold(a,'on')
paths={[12 11 16 21],[12 17 22 21],[12 7 6 11 16 21]};L=gobjects(3,1);
for k=[3 1 2],j=paths{k};y=n.y_m(j);if k==1,y(2:end)=y(2:end)+9;end
 L(k)=plot(a,n.x_m(j),y,'-o','LineWidth',2.3,'Color',cc(k,:),'MarkerFaceColor','w');end
text(a,[480 910 270],[335 37 340],{'12','21','7'},'FontSize',12,'HorizontalAlignment','center')
ylim(a,[0 485]);xlim(a,[170 1000]);xlabel(a,'东向距离（m）');ylabel(a,'北向距离（m）');
legend(a,L,{'经 11','经 17','经 7'},'Box','off','Location','north','Orientation','horizontal','FontSize',11)
a=panel("b   5017 号与目的地的直线距离（m）");T=rd(P,"tracks");
for k=0:1
 ix=T.id==5017 & T.dynamic==k & T.min>=28;curve(a,T.min(ix),hypot(T.x_m(ix)-910,T.y_m(ix)-80),k+2,'-');
end
xlim(a,[28 120]);ylim(a,[0 820]);xline(a,45,':','Color',ink);xlabel(a,'时间（min）');legend(a,{'固定路径','风险路径'},'Location','southwest','Box','off','FontSize',11);finish('fork')
make(350);a=panel("a   各种子下少排队的时间（人·分钟）");M=rd(fullfile(root,'supplement','data'),"paired_states");curve(a,1:30,-M.queue,1,'o');xlim(a,[0 31]);xlabel(a,'配对组序号')
a=panel("b   期末多出的未到达人数（人）");histogram(a,M.extraUnfinished,95:5:150,'FaceColor',clay,'EdgeColor','w');xline(a,mean(M.extraUnfinished),'--','Color',ink,'LineWidth',1.5);xlabel(a,'移动雨带减均匀雨（人）');ylabel(a,'配对组数');finish('pairs')
make(355);U=rd(S,"revision");a=panel("a   路段水深平均绝对误差（mm）");v=reshape(U.edgeMAE_mm,3,3)';w=bar(a,v,'grouped');
for k=1:3,w(k).FaceColor=cc(k,:);end
xticks(a,1:3);xticklabels(a,{'原雨量','80%','120%'});legend(a,{'保持','线性','衰减'},'Orientation','horizontal','Location','northoutside','Box','off','FontSize',11)
a=panel("b   路段封闭判错次数");w=bar(a,reshape(U.wrongEdges,3,3)','grouped');for k=1:3,w(k).FaceColor=cc(k,:);end
xticks(a,1:3);xticklabels(a,{'原雨量','80%','120%'});legend(a,{'保持','线性','衰减'},'Orientation','horizontal','Location','northoutside','Box','off','FontSize',11)
finish('trend')
make(362);a=panel("a   逐次决策耗时（ms）");Y=rd(S,"trace");curve(a,Y.start_min,Y.solver_ms,1,'o');xlabel(a,'决策时刻（min）');a.YScale='log';
a=panel("b   执行策略的两个目标");Y=rd(S,"summary");ids=1:6;
scatter(a,Y.person_min(ids)/1e4,Y.risk_min(ids)/1e4,70,sea,'filled');xlabel(a,'限时总耗时（万人·分钟）');ylabel(a,'暴露（万加权人·分钟）');
xlim(a,[26.7 31.2]);ylim(a,[6.3 10.5]);text(a,[27.25 27.5 28.25 29.15],[6.57 7.75 7.32 10.1],{'时间窗','风险与滚动','贪心','固定与距离'},'FontSize',11)
finish('trade')
make(375);a=panel("a   固定样本的交叉熵（nat）");X=rd(fullfile(tiny,'d64_s25111'),"curve");
curve(a,X.step,X.trainLoss,1,'-o');curve(a,X.step,X.valLoss,2,'-o');a.YScale='log';xticks(a,0:96:384);xlim(a,[0 384]);xlabel(a,'参数更新步数');legend(a,{'训练子集','验证集'},'Location','northeast','Box','off')
a=panel("b   验证集字符困惑度");curve(a,X.step,X.valPPL,3,'-o');a.YScale='log';xticks(a,0:96:384);xlim(a,[0 384]);xlabel(a,'参数更新步数');yticks(a,[1 2 5 10 50 150]);yticklabels(a,{'1','2','5','10','50','150'});finish('learn')
make(466);Z=load(fullfile(tiny,'attention.mat'));heads=[1 4];
for k=1:2
 a=panel("第 2 层 · 第 "+heads(k)+" 头");h=imagesc(a,Z.attention(:,:,heads(k)),[0 1]);h.AlphaData=double(~Z.mask);axis(a,'image');a.YDir='reverse';a.YGrid='off';a.Color=[.87 .88 .89];colormap(a,interp1([0 .3 1],[.97 .94 .81;.31 .65 .64;.04 .19 .28],linspace(0,1,256)));
 set(a,'XTick',1:14,'YTick',1:14,'XTickLabel',Z.tokens,'YTickLabel',Z.tokens,'FontSize',11,'TickLength',[0 0],'TickLabelInterpreter','none');xtickangle(a,0);xlabel(a,'键位置');ylabel(a,'查询位置');colorbar(a)
end
finish('heads')
make(354);a=panel("a   相同预算下的验证交叉熵（nat）");X=rd(tiny,"metrics");types=["32","64","96","对角"];
for kk=1:2
 if kk==2,a=panel("b   单次前向时间（ms）");end
 hold(a,'on')
 for j=1:4
  ids=[2 1 3 4];ii=ids(j):4:12;y=X.valLoss(ii);if kk==2,y=X.inference_ms(ii);end
  plot(a,[j-.2 j+.2],mean(y)*[1 1],'-','LineWidth',2.4,'Color',ink);scatter(a,j+[-.12 0 .12],y,56,cc(j,:),'filled')
 end
 if kk==2,ylim(a,[.5 2.25]);else,ylim(a,[.25 .46]);end
 xticks(a,1:4);xticklabels(a,types);xlim(a,[.5 4.5]);xlabel(a,'模型宽度与对角线对照')
end
finish('sizes')
make(370);a=panel("a   字段识别正确率（%）");Q=rd(d("checked"),"audit");groups=["frame","joint","stress","extra","later","syntax"];m=zeros(6,4);
for j=1:6
 ix=Q.split==groups(j);valid=ix & Q.target<6;m(j,:)=[mean(Q.id(ix)==Q.target(ix)) mean(Q.scratch(ix)==Q.target(ix)) mean(Q.accept(valid)) nnz(Q.accept(ix)&Q.target(ix)==6)];
end
w=bar(a,100*m(:,1:2),'grouped');w(1).FaceColor=sea;w(2).FaceColor=clay;xticks(a,1:6);xticklabels(a,["A","B","C","D","E","F"]);ylim(a,[0 110]);legend(a,{'续写后微调','随机初值'},'Location','northoutside','Box','off','Orientation','horizontal','FontSize',11)
a=panel("b   范围内问题的应答率（%）");bar(a,100*m(:,3),.55,'FaceColor',sea);xticks(a,1:6);xticklabels(a,["A","B","C","D","E","F"]);ylim(a,[0 116]);text(a,1:6,100*m(:,3)'+6,compose('%.0f',100*m(:,3)),'HorizontalAlignment','center','FontSize',12)
finish('intents')
function make(h)
 f=figure('Visible','off','Color','w','Position',[80 80 1080 h],'DefaultAxesFontName','宋体','DefaultTextFontName','宋体','DefaultAxesFontSize',14,'DefaultTextColor',ink,'DefaultAxesXColor',ink,'DefaultAxesYColor',ink,'DefaultAxesTitleFontSizeMultiplier',1.04);t=tiledlayout(f,1,2,'Padding','compact','TileSpacing','compact');
end
function ax=panel(str)
 ax=nexttile(t);hold(ax,'on');ax.YGrid='on';title(ax,str);
end
function curve(ax,x0,y0,idx,kind)
 plot(ax,x0,y0,kind,'Color',cc(idx,:),'LineWidth',1.9,'MarkerSize',5);
end
function finish(name)
 manuscriptFonts(f);drawnow;exportgraphics(f,fullfile(out,[name '.png']),'Resolution',210,'BackgroundColor','white');exportgraphics(f,fullfile(out,[name '.pdf']),'ContentType','vector','BackgroundColor','white');close(f)
end
end



