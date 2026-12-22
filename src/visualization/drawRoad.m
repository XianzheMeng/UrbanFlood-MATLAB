function drawRoad(source,dest)
%DRAWROAD Generate two MATLAB figures from one verified road archive.
if ~isfolder(dest), mkdir(dest); end
meta=jsondecode(fileread(fullfile(source,'run.json')));
assert(strcmp(shaRain(fullfile(source,'road.mat')),meta.dataHash),'Road:Hash','Data changed.');
a=load(fullfile(source,'road.mat'),'R'); R=a.R;
ink=[.07 .17 .26]; muted=[.30 .40 .48]; teal=[.00 .43 .44]; red=[.73 .11 .25];
palette=[.07 .46 .50; .84 .59 .06; .66 .28 .07; red];
[f,p]=page("12","封闭总长度首次达到峰值时的路网",meta);
r=R.roads; nodes=R.city.nodes; k=R.mapIndex; b=R.stateCode(k,:)';
m=readtable(fullfile(source,'map.csv'),'TextType','string');
assert(isequal(r.edgeID,m.edgeID) && isequal(m.state,R.stateNames(b)));
ax=axes(f,'Position',[.072 .182 .396 .65],'Color',[.965 .974 .98],...
    'XLim',[0 1000],'YLim',[0 1000],'XTick',0:200:1000,'YTick',0:200:1000,...
    'DataAspectRatio',[1 1 1],'TickDir','out','FontSize',11);
hold(ax,'on'); xlabel(ax,'东向  x  (m)');ylabel(ax,'北向  y  (m)');
for j=1:4
    for i=find(b==j)'
        ids=[r.fromNode(i),r.toNode(i)];
        xy=[nodes.x_m(ids),nodes.y_m(ids)];
        plot(ax,xy(:,1),xy(:,2),'Color',palette(j,:),'LineWidth',2.4+1.6*(j==4));
        if j==4
            mid=mean(xy);
            text(ax,mid(1),mid(2),sprintf('%02d',r.edgeID(i)),'HorizontalAlignment','center',...
                'BackgroundColor',red,'Color','w','Margin',2,'FontSize',10,'FontWeight','bold');
        end
    end
end
plot(ax,nodes.x_m,nodes.y_m,'o','MarkerFaceColor','w','MarkerEdgeColor',ink,'MarkerSize',4);
label(p,.535,.795,sprintf('第 %d 分钟',R.time_s(k)/60),19,ink);
label(p,.93,.79,sprintf('全网  %d 条   /   %.2f km',height(r),sum(r.length_m)/1000),12,muted,'right');
label(p,.535,.69,'通行状态',11,muted);
label(p,.805,.69,'条数',11,muted,'right');label(p,.93,.69,'长度 (km)',11,muted,'right');
zh=["畅通","缓行","限行","封闭"];
for j=1:4
    y=.614-(j-1)*.09;
    line(p,[.535 .935],y+[.045 .045],'Color',[.86 .9 .91]);
    line(p,[.535 .562],[y y],'LineWidth',4,'Color',palette(j,:));
    label(p,.58,y,zh(j)+"   "+R.stateNames(j),11,ink);
    label(p,.805,y,string(nnz(b==j)),13,ink,'right');
    label(p,.93,y,sprintf('%.2f',sum(r.length_m(b==j))/1000),13,ink,'right');
end
label(p,.535,.224,'红色路段上的数字为封闭道路编号。',11,muted);
label(p,.535,.164,'路段颜色、条数与长度取自同一时刻。',11,muted);
finish(f,dest,'12');

i=R.probeIndex; P=R.probe; t=R.time_s/60; x=t(1:end-1);
q=P.queue(:,i); ratio=P.ratio(:,i); closed=R.stateCode(1:end-1,i)==4;
[f,p]=page("33",sprintf('道路 %02d   /   单路段排队压力试验',r.edgeID(i)),meta);
label(p,.094,.833,'待通过人数 / 本分钟可通过名额',12,ink);
label(p,.938,.833,'虚线为满载线，浅红区间为封路，负荷比留空',10,muted,'right');
for j=1:2
    y0=[.545 .197]; ax=axes(f,'Position',[.095 y0(j) .84 .238],'TickDir','out',...
        'XLim',[0 t(end)],'XTick',0:10:t(end),'YGrid','on','GridAlpha',.12,'FontSize',10);
    hold(ax,'on');
    if j==1, top=max(2,10*ceil(1.12*max(ratio,[],'omitnan')/10));
    else, top=max(1,100*ceil(1.1*max(q)/100)); end
    ylim(ax,[0 top]);
    starts=find(diff([false;closed])==1); stops=find(diff([closed;false])==-1)+1;
    for z=1:numel(starts)
        u=t(starts(z)); v=t(stops(z));
        patch(ax,[u v v u],[0 0 top top],[1 .92 .92],'EdgeColor','none');
        if j==1 && v-u>12
            text(ax,(u+v)/2,top*.6,sprintf('%d–%d min  封闭',u,v),...
                'HorizontalAlignment','center','Color',red,'FontSize',11);
        end
    end
    if j==1
        yline(ax,1,'--','Color',muted,'LineWidth',1.2);
        % Draw each valid half-open interval, including the last one before closure.
        for z=1:numel(x)
            if ~isfinite(ratio(z)), continue; end
            col=teal; if ratio(z)>1, col=[.78 .32 .07]; end
            line(ax,t(z:z+1),[1 1]*ratio(z),'Color',col,'LineWidth',2);
            if z>1 && isfinite(ratio(z-1))
                line(ax,[x(z) x(z)],ratio(z-1:z),'Color',col,'LineWidth',1.6);
            end
        end
        ylabel(ax,'负荷比 (倍)'); set(ax,'XTickLabel',[]);
    else
        stairs(ax,t,[0;q],'Color',teal,'LineWidth',2.3);
        ylabel(ax,'等待人数 (人)'); xlabel(ax,'模拟时间 (min)');
        label(p,.094,.482,'每分钟结束时的队列',12,ink);
        label(p,.938,.482,sprintf('峰值 %d 人    /    期末 %d 人',max(q),q(end)),11,teal,'right');
    end
end
label(p,.955,.042,'橙线表示超载。独立输入试验，未接入人员疏散。',10,muted,'right');
finish(f,dest,'33');
manifest=table(["12";"33"],["道路风险与长度";"单路段排队压力试验"],...
    repmat(string(meta.run),2,1),repmat(string(meta.path)+"/road.mat",2,1),...
    string(meta.path)+["/F12.png";"/F33.png"],repmat(string(datetime('now','Format','yyyy-MM-dd HH:mm:ss')),2,1),...
    repmat("S04 / 合成示例数据 / 种子 "+meta.seed,2,1),repmat(string(meta.configHash),2,1),...
    repmat("drawRoad",2,1),["封闭总长度首次达峰时各等级道路";"累计等待人分钟最高道路的独立加载试验"],...
    ["同刻地图、数量和长度";"半开区间计数，关闭时比值缺失"],...
    ["地图逐边匹配 map.csv";"probe.csv 逐步守恒，人员疏散未接入"],["PASS";"PARTIAL"],...
    'VariableNames',{'figure_id','title','source_run_id','data_file','image_file','generation_time',...
    'notes','config_hash','plot_function','caption','implementation','acceptance','status'});
writetable(manifest,fullfile(dest,'figure_manifest.csv'));
end

function [f,p]=page(id,title,meta)
f=figure('Visible','off','Color','w','Position',[10 10 1240 700],...
    'DefaultAxesFontName','Microsoft YaHei','DefaultTextFontName','Microsoft YaHei',...
    'DefaultTextInterpreter','none','DefaultAxesFontSize',11);
p=axes(f,'Position',[0 0 1 1],'Visible','off','XLim',[0 1],'YLim',[0 1]); hold(p,'on');
rectangle(p,'Position',[.002 .003 .996 .994],'EdgeColor','w','LineWidth',.1);
label(p,.04,.94,id,20,[0 .43 .44]);label(p,.109,.94,title,17,[.07 .17 .26]);
label(p,.955,.94,"S04   /   合成示例数据   /   种子 "+meta.seed,10,[.3 .4 .47],'right');
line(p,[.04 .96],[.89 .89],'Color',[.72 .82 .84]);
label(p,.04,.042,meta.run+"    /    MATLAB",9,[.3 .4 .47]);
end

function label(p,x,y,s,n,col,align)
if nargin<7, align='left'; end
h=text(p,x,y,s,'Color',col,'FontSize',n,'HorizontalAlignment',align);
if n>14, h.FontWeight='bold'; end
end

function finish(f,dest,id)
exportgraphics(f,fullfile(dest,['F' id '.png']),'Resolution',240);
exportgraphics(f,fullfile(dest,['F' id '.pdf']),'ContentType','vector');
delete(f)
end


