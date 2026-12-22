function chapterFigures
%CHAPTERFIGURES Rebuild the additional manuscript figures from archived measurements.
oldFigurePath=path; fontPathGuard=onCleanup(@()path(oldFigurePath));
addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))),'src','visualization'));
here=fileparts(mfilename('fullpath'));root=fileparts(here);out=fullfile(here,'插图');
if ~isfolder(out),mkdir(out);end
c=fullfile(root,'reports','phase1','C01_20261217_170419_265');
r=fullfile(root,'reports','phase2','R02_20261217_174414_155');
read=@(folder,n)readtable(fullfile(folder,n+".csv"),'TextType','string');
p=fullfile(root,'paper','data');d=fullfile(root,'supplement','data');
sea=[.09 .39 .37];clay=[.70 .30 .16];ink=[.15 .21 .25];blue=[.20 .36 .59];
n=read(c,"nodes");e=read(c,"roads");b=read(c,"buildings");z=readmatrix(fullfile(c,'Z_south_first_m.csv'));
s=read(c,"shelters");f=page(455);t=tiledlayout(f,1,2,'Padding','compact','TileSpacing','compact');
a=nexttile(t);imagesc(a,5:10:995,5:10:995,z);axis(a,'xy','image');
colormap(a,interp1([0 .25 .6 1],[.10 .33 .41;.45 .67 .65;.95 .91 .74;.68 .42 .24],linspace(0,1,256)));
colorbar(a);title(a,'a   地面高程（m）');coord(a)
a=nexttile(t);hold(a,'on');ij=[e.fromNode,e.toNode]';plot(a,n.x_m(ij),n.y_m(ij),'Color',[.58 .63 .63],'LineWidth',1.2);
scatter(a,b.x_m,b.y_m,b.persons*.22,sea,'filled')
plot(a,s.x_m,s.y_m,'s','MarkerSize',12,'MarkerFaceColor',clay,'MarkerEdgeColor','w')
for j=1:4
  text(a,s.x_m(j),s.y_m(j)+sign(s.y_m(j)-500)*52,"S"+j,'HorizontalAlignment','center','Color',ink,'FontSize',12)
end
axis(a,'equal');xlim(a,[0 1000]);ylim(a,[0 1000]);title(a,'b   建筑人口与避难点');coord(a);finish(f,'city')
f=page(435);t=tiledlayout(f,1,2,'Padding','compact','TileSpacing','compact');
for j=1:2
 a=nexttile(t);hold(a,'on');if j==1,x=readmatrix(fullfile(r,'S04_24min_mmph.csv'));hd='a   第 24 分钟雨强（mm/h）';else,x=readmatrix(fullfile(r,'S04_total_mm.csv'));hd='b   整场累计降水（mm）';end
 imagesc(a,5:10:995,5:10:995,x);axis(a,'xy','image');colormap(a,interp1([0 .5 1],[.98 .95 .84;.33 .66 .63;.09 .22 .36],linspace(0,1,256)));
 colorbar(a);title(a,hd);coord(a)
end
finish(f,'clouds');
f=page(380);t=tiledlayout(f,1,2,'Padding','compact','TileSpacing','compact');q=read(r,"curves");
for j=1:2
 a=nexttile(t);hold(a,'on');for k=2:3
 ii=q.id=="S0"+k; y=q.intensity_mmph;if j==2,y=q.depth_mm;end
 cc=[sea;clay];plot(a,q.time_min(ii),y(ii),'Color',cc(k-1,:),'LineWidth',2.4)
 end
 xlim(a,[0 60]);xlabel(a,'时间（min）');a.YGrid='on';
 if j==1,title(a,'a   全城平均雨强（mm/h）');ylim(a,[0 73]);else,title(a,'b   累计面雨量（mm）');ylim(a,[0 34]);end
 legend(a,{'单峰','双峰'},'Location','northwest','Box','off','Orientation','horizontal','FontSize',11)
end
finish(f,'profiles')
f=page(385);t=tiledlayout(f,1,2,'Padding','compact','TileSpacing','compact');
a=nexttile(t);hold(a,'on');w=read(fullfile(root,'data','people'),"walk");x=0:.002:.72;
plot(a,x,1.25./(1+1.1049*x.^.6955),'Color',ink,'LineWidth',2);
idx=w.subset=="fit";scatter(a,w.depth_m(idx),w.mean_mps(idx),55,sea,'filled');scatter(a,w.depth_m(~idx),w.mean_mps(~idx),63,clay,'d','filled')
xlabel(a,'水深（m）');title(a,'a   涉水步速（m/s）');ylim(a,[.6 1.32]);xlim(a,[0 .75]);legend(a,{'拟合曲线','拟合点','留出点'},'Box','off','Location','northeast','FontSize',11)
a.YGrid='on';a=nexttile(t);hold(a,'on');T=read(d,"example_events");ids=[2 4 12];cc=[sea;clay;blue];
for k=1:3
 y=4-k;h=T(T.id==1779 & T.scenario==ids(k),:);start=h.start_s(h.edge==25 & h.state==3)/60;
 if k==2,stop=45;else,stop=h.start_s(h.edge==1)/60;end
 plot(a,[start stop],[y y],'-o','Color',cc(k,:),'MarkerFaceColor',cc(k,:),'LineWidth',3);
 if k==2,plot(a,[45 49],[y y],'--','LineWidth',2,'Color',clay);end
end
xline(a,45,':','Color',ink);xlim(a,[30 49]);ylim(a,[.45 3.5]);yticks(a,1:3);yticklabels(a,{'停用雨水口','移动雨带','均匀雨'});xticks(a,[31 35 40 45 49])
title(a,'b   1779 号在 25 号路的行程');xlabel(a,'降雨开始后（min）');finish(f,'people')
f=page(385);t=tiledlayout(f,1,2,'Padding','compact','TileSpacing','compact');a=nexttile(t);hold(a,'on');
g=read(p,"ga");plot(a,[.5 10.5],repmat(g.dpOptimum(1),1,2),'--','Color',clay,'LineWidth',1.8)
scatter(a,1:10,g.lastBest,57,sea,'filled');xlim(a,[.5 10.5]);ylim(a,[356.45 358.55]);xticks(a,1:10);a.YGrid='on';xlabel(a,'独立运行序号');title(a,'a   冻结决策记录后的目标值')
legend(a,{'动态规划','遗传算法'},'Orientation','horizontal','Location','south','Box','off','FontSize',11)
a=nexttile(t);hold(a,'on');h=read(p,"trace");plot(a,h.start_min(1:111),h.actual_arrivals(1:111),'Color',sea,'LineWidth',2);plot(a,h.start_min(1:111),h.forecast_arrivals(1:111),'Color',clay,'LineWidth',1.8);
xlim(a,[0 110]);ylim(a,[0 5500]);title(a,'b   未来十分钟新增到达人数');xlabel(a,'预测起点（min）');a.YGrid='on';legend(a,{'执行回放','分组预测'},'Location','northeast','Box','off','FontSize',11)
finish(f,'control')
f=page(370);t=tiledlayout(f,1,2,'Padding','compact','TileSpacing','compact');u=read(p,"tiny");v=read(p,"errors");
for k=1:2
 a=nexttile(t);if k==1,xx=100*u.testAcc([2 1 3 4]);names={'宽 32','宽 64','宽 96','仅对角'};hd='a   总体下一字符准确率（%）';else,xx=100*v.accuracy;names={'数字','其他字符','结束符'};hd='b   宽 64 模型的分项准确率（%）';end
 bars=bar(a,xx,.55,'FaceColor','flat');bars.CData=repmat(sea,numel(xx),1);if k==2,bars.CData(1,:)=clay;end
 xticks(a,1:numel(xx));xticklabels(a,names);text(a,1:numel(xx),xx+5,compose('%.2f',xx),'FontSize',13,'HorizontalAlignment','center');ylim(a,[0 116]);a.YGrid='on';box(a,'off');title(a,hd)
end
finish(f,'tokens')
function coord(ax)
 xticks(ax,0:250:1000);yticks(ax,0:250:1000);xlabel(ax,'东向距离（m）');ylabel(ax,'北向距离（m）');
end
function f=page(h)
 f=figure('Visible','off','Color','w','Units','pixels','Position',[55 45 1090 h],...
 'DefaultAxesFontName','宋体','DefaultTextFontName','宋体','DefaultAxesFontSize',14,'DefaultTextColor',ink,'DefaultAxesXColor',ink,'DefaultAxesYColor',ink,'DefaultAxesTitleFontSizeMultiplier',1.05);
end
function finish(f,name)
 manuscriptFonts(f);drawnow;exportgraphics(f,fullfile(out,[name '.png']),'Resolution',230,'BackgroundColor','white');exportgraphics(f,fullfile(out,[name '.pdf']),'ContentType','vector','BackgroundColor','white');close(f)
end
end

