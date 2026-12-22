function plotTracks
%PLOTTRACKS MATLAB illustrations from the paired and threshold tables.
oldFigurePath=path; fontPathGuard=onCleanup(@()path(oldFigurePath));
addpath(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))),'src','visualization'));
home=fileparts(fileparts(mfilename('fullpath')));
read=@(n)readtable(fullfile(home,'data',n+".csv"),'TextType','string');
s=read("state_effects");g=read("threshold");p=read("mean_profile_delta");
out=fullfile(home,'figures');if ~isfolder(out),mkdir(out);end
sea=[.09 .39 .37];clay=[.70 .30 .16];ink=[.15 .21 .25];blue=[.20 .36 .59];
f=canvas(1120,420);t=tiledlayout(f,1,2,'Padding','compact','TileSpacing','compact');
a=nexttile(t);hold(a,'on');
labels={'准备','接入','路段行走','排队','节点受阻','路段受阻'};
x=s.estimate(1:6)/1000;
for j=1:6
    col=clay;if x(j)<0,col=sea;end
    barh(a,j,x(j),.52,'FaceColor',col,'EdgeColor','none');
    errorbar(a,x(j),j,x(j)-s.lo95(j)/1000,s.hi95(j)/1000-x(j),'horizontal','Color',ink,'LineWidth',1.5,'CapSize',9);
end
yticks(a,1:6);yticklabels(a,labels);ylim(a,[.4 6.6]);a.YDir='reverse';
xline(a,0,'Color',ink);a.XGrid='on';a.GridAlpha=.1;box(a,'off');
xlabel(a,'累计时间差（千人·分钟）');title(a,'a   各状态的时间差及 95% 置信区间')
a=nexttile(t);hold(a,'on');
plot(a,p.sec/60,p.state4,'Color',sea,'LineWidth',2.5);
plot(a,p.sec/60,p.state6,'Color',clay,'LineWidth',2.5);
plot(a,p.sec/60,-p.state5,'Color',blue,'LineWidth',2.2,'LineStyle','--');
xline(a,45,':','Color',ink,'HandleVisibility','off');
yline(a,0,'Color',ink,'HandleVisibility','off');xlim(a,[10 120]);ylim(a,[-215 450]);xticks(a,[10 30 45 60 90 120]);
a.YGrid='on';a.GridAlpha=.12;box(a,'off');xlabel(a,'降雨开始后（分钟）');ylabel(a,'人数差（人）');
title(a,'b   每 10 秒对齐的人员状态');
legend(a,{'排队','受阻','尚未到达'},'Location','best','Box','off','FontSize',11);
finish(f,'states');
f=canvas(1120,370);t=tiledlayout(f,1,2,'Padding','compact','TileSpacing','compact');
for j=1:2
    a=nexttile(t);hold(a,'on');
    if j==1
        y=g.extraUnfinished;col=sea;hd='a   移动雨带比均匀雨多出多少未到达者';
        ylab='未到达人数差（人）';
    else
        y=g.netGain;col=clay;hd='b   停用 13 号雨水口后的到达人数变化';
        ylab='到达人数差（人）';
    end
    spread=max(1,max(y)-min(y));ylim(a,[min([y;0])-.13*spread,max([y;0])+.28*max(spread,max(abs(y)))]);
    xlim(a,[244 256]);xticks(a,g.mm);xtickangle(a,40);yline(a,0,':','Color',ink);a.YGrid='on';a.GridAlpha=.12;
    plot(a,g.mm,y,'o','MarkerFaceColor',col,'Color',col,'MarkerSize',9);
    text(a,g.mm,y+.09*diff(ylim(a)),string(y),'HorizontalAlignment','center','FontSize',13,'Color',ink);
    title(a,hd);ylabel(a,ylab);xlabel(a,'封路水深阈值（毫米）');box(a,'off')
end
finish(f,'threshold');
    function fig=canvas(w,h)
        fig=figure('Visible','off','Color','w','Units','pixels','Position',[50 50 w h],...
            'DefaultAxesFontName','宋体','DefaultTextFontName','宋体',...
            'DefaultAxesFontSize',13,'DefaultAxesXColor',ink,'DefaultAxesYColor',ink,...
            'DefaultTextColor',ink,'DefaultAxesTitleFontSizeMultiplier',1.06);
    end
    function finish(fig,n)
        manuscriptFonts(fig);drawnow;exportgraphics(fig,fullfile(out,[n '.png']),'Resolution',240,'BackgroundColor','white');
        exportgraphics(fig,fullfile(out,[n '.pdf']),'ContentType','vector','BackgroundColor','white');
        close(fig)
    end
end


