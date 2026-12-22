function app_figure(folder,out)
%APP_FIGURE Plot the paired run audit without resimulation. Units in data headers.
F=readtable(fullfile(folder,'flux.csv'));R=readtable(fullfile(folder,'roads.csv'));
P=readtable(fullfile(folder,'paired.csv'));delta=F.offArrived-F.arrived;
ix=R.edge==25&R.minute==45;assert(nnz(ix)==1&&sum(P.offArrived-P.baseArrived)==delta(end));
f=figure('Visible','off','Position',[50 50 1220 738],'Color','w');
guard=onCleanup(@()close(f));
t=tiledlayout(f,2,2,'TileSpacing','compact','Padding','loose');
sea=[0 .40 .43];ink=[.08 .20 .32];orange=[.79 .32 .075];font='Microsoft YaHei';
a=nexttile(t,[1 2]);plot(a,F.min,delta,'Color',sea,'LineWidth',2.2);hold(a,'on');
yline(a,0,':','Color',ink);xlim(a,[0 120]);ylim(a,[min(delta)-4 max(delta)+6]);
scatter(a,120,delta(end),45,sea,'filled','Clipping','off');
text(a,118,delta(end)+5,sprintf('期末  %+d 人',delta(end)),'HorizontalAlignment','right','FontName',font,'Color',sea);
xlabel(a,'仿真时间 / min');ylabel(a,'累计到达人数差 / 人');title(a,'A    停用 13 号雨水口减去全开基准','HorizontalAlignment','center');
b=nexttile(t);hold(b,'on');edges=unique(R.edge);[~,id]=ismember(R.edge,edges);
for j=1:2
    k=(R.offState>R.baseState)==(j==1);col={orange,sea};mark={'^','v'};
    scatter(b,R.minute(k),id(k),14,col{j},mark{j},'filled');
end
yticks(b,1:numel(edges));yticklabels(b,string(edges));ylim(b,[.3 numel(edges)+1.7]);xlim(b,[25 95]);
xlabel(b,'仿真时间 / min');ylabel(b,'道路编号');title(b,'B    状态有差异的分钟（局部放大）');
legend(b,{'管制加严','管制放宽'},'Orientation','horizontal','Location','northwest','Box','off','FontSize',10);
c=nexttile(t);hold(c,'on');threshold=250;
value=1000*[R.base_m(ix) R.off_m(ix)]-threshold;
bar(c,1,value(1),.46,'FaceColor',orange,'EdgeColor','none');bar(c,2,value(2),.46,'FaceColor',sea,'EdgeColor','none');
yline(c,0,'-','Color',ink);ylim(c,[-1.25 1.25]);xlim(c,[.4 2.6]);
for j=1:2
    text(c,j,value(j)+.17*sign(value(j)),sprintf('%+.3f mm',value(j)),'HorizontalAlignment','center','Color',ink);
end
xticks(c,[1 2]);xticklabels(c,{'全开 · 封闭','停用 · 限制'});ylabel(c,'相对 250 mm 阈值的水深差 / mm');title(c,'C    第 45 分钟的 25 号道路');
for ax=[a b c]
    set(ax,'FontName',font,'FontSize',11,'Box','off','XColor',ink,'YColor',ink,'GridAlpha',.13);
    grid(ax,'on');ax.Title.Color=ink;ax.Title.FontSize=14;
end
title(t,'附图 A12    雨水口干预与道路阈值响应','FontName',font,'FontWeight','bold','FontSize',18,'Color',ink);
xlabel(t,'S04    /    合成城市    /    雨团种子 24104    /    人员种子 24107    /    单次配对','FontName',font,'FontSize',11,'Color',ink);
exportgraphics(f,fullfile(out,'A12.png'),'Resolution',240);exportgraphics(f,fullfile(out,'A12.pdf'),'ContentType','vector');
end


