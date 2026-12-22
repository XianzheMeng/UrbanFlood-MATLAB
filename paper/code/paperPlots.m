function paperPlots
%PAPERPLOTS Manuscript artwork. Every panel is drawn directly in MATLAB.
oldFigurePath=path; fontPathGuard=onCleanup(@()path(oldFigurePath));
addpath(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))),'src','visualization'));
base=fileparts(fileparts(mfilename('fullpath')));d=fullfile(base,'data');out=fullfile(base,'figures');
if ~isfolder(out),mkdir(out);end
rd=@(n)readtable(fullfile(d,n+".csv"),'TextType','string');
sea=[.10 .40 .36];clay=[.74 .30 .16];blue=[.20 .36 .55];ink=[.17 .23 .24];gold=[.72 .52 .12];
font='宋体';colors=[.53 .57 .55;sea;gold;clay;blue];
A=rd("H2");B=rd("H4");T=rd("case3");U=rd("case1");
assert(max(abs(A.rain_m3-B.rain_m3))<1e-6);
% Paired map, with a shared depth range and the true street geometry.
[f,t]=sheet(1,2,480);
for k=1:2
    a=nexttile(t);S=load(fullfile(d,"H"+(2*k)+".mat"),'frames','R');
    city=S.R.city;n=city.nodes;e=city.roads;b=city.shelters;
    imagesc(a,city.terrain.xCenters,city.terrain.yCenters,S.frames(:,:,2)*100);
    axis(a,'xy','image');hold(a,'on');caxis(a,[0 30]);
    ix=[e.fromNode e.toNode]';x=n.x_m(ix);y=n.y_m(ix);
    plot(a,x,y,'Color',[.41 .48 .47],'LineWidth',.9);
    closed=S.R.stateCode(46,:)==4;
    plot(a,x(:,closed),y(:,closed),'Color',clay,'LineWidth',3.8);
    plot(a,b.x_m,b.y_m,'s','MarkerFaceColor',ink,'MarkerEdgeColor','w','MarkerSize',10);
    xticks(a,0:250:1000);yticks(a,0:250:1000);xlabel(a,'东向距离 (m)');ylabel(a,'北向距离 (m)');
    names=["a   均匀降雨    /    1 条封闭","b   移动雨带    /    4 条封闭"];title(a,names(k));
end
colormap(f,interp1([0 .05 .2 .5 1],[.975 .966 .93;.83 .91 .88;.45 .75 .77;.19 .48 .62;.11 .24 .38],linspace(0,1,256)));
cb=colorbar(a);cb.Layout.Tile='east';cb.Label.String='水深 (cm)';cb.Ticks=0:5:30;
saveart(f,'streets');
[f,t]=sheet(2,2,630);
a=nexttile(t);hold(a,'on');
for k=[1 2 3 4 5]
    h=rd("H"+k);plot(a,h.minute,h.wet_m2/1e4,'Color',colors(k,:),'LineWidth',1.9);
end
label(a,'a   水深达到 5 cm 的面积','面积 (ha)');xlim(a,[0 120]);ylim(a,[0 25])
legend(a,{'恒定','单峰','双峰','移动','长雨'},'Location','northwest','NumColumns',2,'FontSize',11,'Box','off');
pair(nexttile(t),A.wet_m2/1e4,B.wet_m2/1e4,'b   相同面雨量下的积水','面积 (ha)');
pair(nexttile(t),100*A.lostCap,100*B.lostCap,'c   全路网名义通行能力损失','损失 (%)');
pair(nexttile(t),T.blocked,U.blocked,'d   当时处于受阻状态的人数','受阻 (人)');
saveart(f,'timing');
Y=rd("differences");
[f,t]=sheet(1,2,365);
a=nexttile(t);scatter(a,Y.extra,Y.time/1e3,55,sea,'filled');label(a,'a   每个点代表一对人群','总时间差 (千人·分钟)','未到达人数差 (人)');
a=nexttile(t);hold(a,'on');l=0:10:1600;
plot(a,l,(Y.time+Y.extra*l)'/10925,'Color',[.84 .85 .81],'LineWidth',1);
yline(a,0,':','Color',ink);plot(a,l,(mean(Y.time)+mean(Y.extra)*l)/10925,'Color',clay,'LineWidth',3);
p=-mean(Y.time)/mean(Y.extra);plot(a,p,0,'o','MarkerFaceColor',ink,'MarkerEdgeColor',ink);
text(a,p-50,.9,'784','HorizontalAlignment','right','Color',ink,'FontSize',14,'FontWeight','bold');
label(a,'b   未到达惩罚改变平均排序','人均损失差 (min)','每人附加惩罚 (min)');xlim(a,[0 1600]);
saveart(f,'tradeoff');
[f,t]=sheet(1,2,355);C=rd("population");V=rd("shelters");
a=nexttile(t);bar(a,1:3,C.queuePeak,.56,'FaceColor',sea,'EdgeColor','none');
xticks(a,1:3);xticklabels(a,string(C.population));ylim(a,[0 900]);text(a,1:3,C.queuePeak+46,string(C.queuePeak),'HorizontalAlignment','center','FontSize',13);
label(a,'a   固定道路与床位','峰值排队 (人)','参与疏散 (人)');
a=nexttile(t);hold(a,'on');for k=1:2
    mask=V.regime==k;cc=[sea;clay];plot(a,1:4,100*V.arrived(mask)/10925,'-o','Color',cc(k,:),'LineWidth',2.7,'MarkerFaceColor',cc(k,:));
end
xlim(a,[.85 4.15]);xticks(a,1:4);ylim(a,[0 107]);legend(a,{'总计 11 800 个床位','每处 2 950 个床位'},'Location','southeast','Box','off','FontSize',12)
label(a,'b   两种床位约束','到达比例 (%)','开放避难点 (处)');saveart(f,'resources');
[f,t]=sheet(1,2,360);
for k=1:2
    if k==1,ids=[6 7 4 8];x=[0 25 100 150];name='a   泵额定流量 (%)';yl='相对基准的峰深差 (mm)';
    else,ids=[9 10 11 4];x=[220 550 1100 2200];name='b   调蓄容积 (m³)';yl='累计回溢 (mL)';end
    y=x;
    for j=1:4
        h=rd("H"+ids(j));if k==1,y(j)=1e3*(max(h.depth_m)-max(B.depth_m));else,y(j)=1e6*h.overflow_m3(end);end
    end
    a=nexttile(t);hold(a,'on');plot(a,x,y,'o','MarkerFaceColor',blue,'MarkerEdgeColor',blue,'MarkerSize',9);
    if k==1,ylim(a,[-.08 .65]);xlim(a,[-13 165]);else,ylim(a,[-1 10]);xlim(a,[0 2450]);end
    yline(a,0,':','Color',ink);xticks(a,x);
    text(a,x,y+.1*max(y),compose('%.3f',y),'HorizontalAlignment','center','FontSize',12);
    label(a,name,yl,'');
end
saveart(f,'drainage');
[f,t]=sheet(1,2,360);G=rd("grid");g=G([3 1 2 6],:);assert(isequal(g.id,["T1";"T2";"T4";"G5"]));
a=nexttile(t);bar(a,1:4,1000*(g.peak_m-g.peak_m(1)),.52,'FaceColor',blue,'EdgeColor','none');
xticks(a,1:4);xticklabels(a,{'1 s','2 s','4 s','5 m / 1 s'});ylim(a,[0 3]);
text(a,1:4,1000*(g.peak_m-g.peak_m(1))+.19,compose('%.3f',1000*(g.peak_m-g.peak_m(1))),'HorizontalAlignment','center','FontSize',12);
label(a,'a   城市地表算例','峰深差 (mm)','前三组网格间距均为 10 m');
a=nexttile(t);D=rd("disk");loglog(a,D.dx_m,D.relL1,'-o','Color',sea,'LineWidth',2.4,'MarkerFaceColor',sea);
xticks(a,sort(D.dx_m));xticklabels(a,string(sort(D.dx_m)));xlim(a,[.02 .25]);
label(a,'b   平底黏性扩散解析检验','相对 L1 误差','网格间距 (m)');saveart(f,'resolution');
    function [fig,tiles]=sheet(r,c,h)
        fig=figure('Visible','off','Color','w','Units','pixels','Position',[40 40 1120 h],...
            'DefaultAxesFontName',font,'DefaultAxesFontSize',13,'DefaultTextFontName',font,...
            'DefaultAxesXColor',ink,'DefaultAxesYColor',ink,'DefaultTextColor',ink,'DefaultAxesTitleFontSizeMultiplier',1.1);
        tiles=tiledlayout(fig,r,c,'Padding','compact','TileSpacing','compact');
    end
    function pair(ax,u,v,name,yl)
        hold(ax,'on');plot(ax,A.minute,u,'Color',sea,'LineWidth',2.5);
        plot(ax,B.minute,v,'Color',clay,'LineWidth',2.5);
        xline(ax,45,':','Color',ink,'HandleVisibility','off');xlim(ax,[0 120]);
        label(ax,name,yl);legend(ax,{'均匀','移动'},'Location','best','FontSize',11,'Box','off');
    end
    function label(ax,name,yl,xl)
        if nargin<4,xl='降雨开始后 (min)';end
        title(ax,name);ylabel(ax,yl);xlabel(ax,xl);box(ax,'off');ax.YGrid='on';ax.GridAlpha=.12;ax.TickDir='out';
    end
    function saveart(fig,name)
        manuscriptFonts(fig);drawnow;exportgraphics(fig,fullfile(out,[name '.png']),'Resolution',240,'BackgroundColor','white');
        exportgraphics(fig,fullfile(out,[name '.pdf']),'ContentType','vector','BackgroundColor','white');
        close(fig);disp(name)
    end
end

