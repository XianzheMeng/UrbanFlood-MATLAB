function drawCity(source,dest)
%DRAWCITY Redraw six maps using saved MATLAB data only. No visible windows.
% source contains run.json and city.mat. dest must not already contain maps.
if ~isfolder(dest), mkdir(dest); end
assert(isempty(dir(fullfile(dest,'F0*'))),'City:Old','Choose a fresh figure destination.');
a=load(fullfile(source,'city.mat'),'s'); s=a.s;
meta=jsondecode(fileread(fullfile(source,'run.json')));
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
reg=readtable(fullfile(root,'reports','figure_manifest.csv'),'TextType','string','VariableNamingRule','preserve');
reg.figure_id=compose('%02d',str2double(string(reg.figure_id)));
for field=["source_run_id","data_file","image_file","generation_time","notes","config_hash","plot_function","caption"]
    reg.(field)=strings(height(reg),1);
end
t=s.terrain; B=s.buildings; V=s.nodes; E=s.roads; N=s.drains; Q=s.pipes; S=s.shelters;
R=s.service; c=s.cfg;
ink=[.08 .18 .25]; teal=[.015 .43 .44]; amber=[.84 .32 .105]; grey=[.36 .44 .5];
palette=[.025 .43 .46;.87 .41 .16;.28 .35 .72;.58 .28 .58];
titles=["地形高程与城市骨架","土地利用与地表糙率","建筑类型与初始人口","道路等级与网络连通性","排水网络与调蓄设施","容量约束下的服务范围"];
caps=["等高线间隔 0.5 m。建筑仅叠加轮廓，填洼量按裸地计算。",...
    "每格只归入一种用地。屋面按光滑混凝土作材料近似。",...
    "数字为建筑编号，圆面积正比于在场人数，色块表示建筑类型。",...
    "编号为路口与边界节点。所有道路双向开放，未施加降雨。",...
    "箭头仅表示设计方向。26 号池由泵排向 27 号出口。",...
    "颜色表示主要分配点，黑环表示分流建筑。细线仅示关联。"];
for n=1:6
    f=figure('Visible','off','Color','w','Units','pixels','Position',[10 10 1120 785],...
        'DefaultAxesFontName','Microsoft YaHei','DefaultTextFontName','Microsoft YaHei',...
        'DefaultTextInterpreter','none','DefaultAxesFontSize',11);
    closed=onCleanup(@()delete(f));
    ax=axes(f,'Position',[.072 .139 .52 .742]); hold(ax,'on');
    side=axes(f,'Position',[.646 .126 .328 .77],'Visible','off','XLim',[0 1],'YLim',[0 1]); hold(side,'on');
    canvas=axes(f,'Position',[0 0 1 1],'Visible','off','XLim',[0 1],'YLim',[0 1]); hold(canvas,'on');
    % Keep outer padding in tight PDF export without altering the data limits.
    line(canvas,[0 0 1 1],[0 1 1 0],'Color','white','LineWidth',.1);
    txt(canvas,.047,.952,sprintf('%02d',n),20,teal,'bold');
    txt(canvas,.105,.953,titles(n),18,ink,'bold');
    txt(canvas,.656,.951,sprintf('%s    /    合成示例数据',c.id),11,grey,'normal');
    line(canvas,[.047 .95],[.909 .909],'Color',[.77 .83 .85]);
    txt(canvas,.048,.029,sprintf('种子 %d   ·   %s   ·   city.mat',c.seed,meta.run),9,grey,'normal');
    txt(canvas,.52,.029,caps(n),9,grey,'normal');
    set(ax,'YDir','normal','DataAspectRatio',[1 1 1],'Layer','top','TickDir','out','Box','on',...
        'XLim',[0 1000],'YLim',[0 1000],'XTick',0:200:1000,'YTick',0:200:1000,...
        'XColor',ink,'YColor',ink,'Color',[.965 .978 .98]);
    xlabel(ax,'东向距离  x  (m)'); ylabel(ax,'北向距离  y  (m)');
    switch n
        case 1
            imagesc(ax,t.xCenters,t.yCenters,t.Z);
            colormap(ax,interp1(linspace(0,1,6),[.09 .32 .50;.25 .60 .66;.66 .83 .75;.96 .91 .70;.88 .65 .38;.65 .35 .2],linspace(0,1,256)));
            contour(ax,t.xCenters,t.yCenters,t.Z,0:.5:30,'Color',[.38 .48 .49],'LineWidth',.45);
            streets(ax,V,E,[.95 .97 .95],1.6);
            for k=1:height(B), block(ax,B,k,'none',[.2 .28 .31]); end
            scatter(ax,N.x_m(1:25),N.y_m(1:25),25,ink,'filled','MarkerEdgeColor','w');
            scatter(ax,N.x_m(26),N.y_m(26),90,amber,'s','filled','MarkerEdgeColor','w');
            scatter(ax,N.x_m(27),N.y_m(27),70,ink,'v','filled','Clipping','off');
            header(side,'高程  /  m',ink);
            cb=colorbar(ax,'southoutside'); cb.Position=[.654 .762 .295 .024]; cb.FontSize=10;
            ax.Position=[.072 .139 .52 .742];
            [low,i]=min(t.Z,[],'all'); [high,j]=max(t.Z,[],'all');
            [X,Y]=meshgrid(t.xCenters,t.yCenters);
            note(side,.73,sprintf('最低    %.2f m    (%d, %d)',low,X(i),Y(i)),ink);
            note(side,.655,sprintf('最高    %.2f m    (%d, %d)',high,X(j),Y(j)),ink);
            note(side,.58,sprintf('全域均值    %.2f m',mean(t.Z,'all')),ink);
            note(side,.47,'白线  道路      细框  建筑',grey);
            note(side,.40,'圆点  雨水口    方块  泵池',grey);
            note(side,.33,'三角  南界出口',grey);
            metric(side,sprintf('%.0f m³',t.fillVolume_m3),'指定出口下的几何填洼量',teal);
        case 2
            colors=[.53 .75 .59;.91 .84 .67;.25 .33 .39;.64 .70 .79];
            imagesc(ax,t.xCenters,t.yCenters,t.landUse,[1 4]); colormap(ax,colors);
            header(side,'用地构成',ink);
            names=["短草地","裸土地","沥青路面","建筑屋面"];
            note(side,.843,'类型',grey); txt(side,.43,.843,'占比',11,grey,'normal'); txt(side,.77,.843,'糙率 n',11,grey,'normal');
            for k=1:4
                y=.74-(k-1)*.124; key(side,y,colors(k,:),names(k));
                txt(side,.43,y,sprintf('%5.2f%%',100*nnz(t.landUse==k)/numel(t.Z)),11,ink,'normal');
                txt(side,.77,y,sprintf('%.3f',c.roughness(k)),11,ink,'normal');
            end
            text(side,.025,.275,'[ n ]  =  s  /  m^{1/3}','Interpreter','tex','FontName','Arial','FontSize',11,'Color',grey);
            metric(side,sprintf('%.2f km²',numel(t.Z)*t.dx*t.dy/1e6),'四类用地合计面积',teal);
        case 3
            % Keep the label bands clear of competing road strokes.
            streets(ax,V,E,[.87 .90 .92],1.2);
            for k=1:height(B)
                color=palette(B.type(k),:);
                block(ax,B,k,.66+.34*color,color);
            end
            scatter(ax,B.x_m,B.y_m,.32*B.persons,ink,'filled');
            for k=1:height(B)
                text(ax,B.x_m(k),B.y_m(k)+B.height_m(k)/2+2,sprintf('%02d',k),'FontSize',8,'Color',ink,...
                    'HorizontalAlignment','center','VerticalAlignment','bottom','FontWeight','bold',...
                    'BackgroundColor',ax.Color,'Margin',.1);
            end
            header(side,'人口源  /  人',ink);
            names=["居住","办公","公共服务"];
            for k=1:3
                y=.815-.1*(k-1); key(side,y,palette(k,:),names(k));
                txt(side,.58,y,string(sum(B.persons(B.type==k))),12,ink,'normal');
            end
            note(side,.48,'圆面积与人数的关系',grey);
            for k=1:3
                scatter(side,.10+.3*(k-1),.38,.32*k*100,ink,'filled');
                txt(side,.055+.3*(k-1),.30,string(100*k),10,ink,'normal');
            end
            metric(side,sprintf('%d 人',sum(B.persons)),sprintf('%d 栋建筑的合成人口',height(B)),teal);
        case 4
            for k=1:height(E)
                idx=[E.fromNode(k) E.toNode(k)]; col=[.51 .65 .71];
                if E.main(k), col=teal; end
                plot(ax,V.x_m(idx),V.y_m(idx),'Color',col,'LineWidth',1.6+2*E.main(k));
            end
            scatter(ax,V.x_m,V.y_m,52,'w','filled','MarkerEdgeColor',ink,'Clipping','off');
            scatter(ax,S.x_m,S.y_m,125,amber,'d','filled');
            scatter(ax,V.x_m(26:27),V.y_m(26:27),80,ink,'s','filled','Clipping','off');
            labels(ax,V.x_m,V.y_m,ink);
            header(side,'无向加权图',ink);
            key(side,.825,teal,'主干路'); key(side,.735,[.51 .65 .71],'支路');
            note(side,.625,'菱形  避难点    方形  出入口',grey);
            note(side,.54,'圆形  路口      26  示例起点',grey);
            note(side,.43,sprintf('%d 个节点     %d 条边',height(V),height(E)),ink);
            G=graph(E.fromNode,E.toNode,E.length_m);
            note(side,.343,sprintf('连通分量  %d     孤立点  %d',max(conncomp(G)),nnz(degree(G)==0)),ink);
            metric(side,sprintf('%.2f km',sum(E.length_m)/1000),'不重复计向的道路总长',teal);
        case 5
            streets(ax,V,E,[.86 .89 .90],2);
            for k=1:height(Q)
                i=Q.from(k); j=Q.to(k); p=[N.x_m(i) N.y_m(i)]; v=[N.x_m(j) N.y_m(j)]-p;
                color=palette(1,:); if Q.pumped(k), color=amber; end
                plot(ax,p(1)+[0 v(1)],p(2)+[0 v(2)],'LineWidth',1.8,'Color',color);
                u=v/norm(v); mid=p+.52*v; scale=min(16,norm(v)*.23);
                tri=mid+scale*[1 0;-.65 .55;-.65 -.55]*[u;-u(2) u(1)];
                patch(ax,tri(:,1),tri(:,2),color,'EdgeColor','none');
            end
            scatter(ax,N.x_m(1:25),N.y_m(1:25),61,teal,'filled','MarkerEdgeColor','w');
            scatter(ax,N.x_m(26),N.y_m(26),65,amber,'s','filled');
            scatter(ax,N.x_m(27),N.y_m(27),64,ink,'v','filled','Clipping','off');
            labels(ax,N.x_m(1:25),N.y_m(1:25),ink);
            txt(ax,515,42,'26',10,ink,'bold'); txt(ax,421,18,'27',10,ink,'bold');
            header(side,'有向排水树',ink);
            key(side,.81,teal,'重力管段与雨水口'); key(side,.71,amber,'调蓄池与泵排段');
            note(side,.59,'三角  外排口    灰线  道路',grey);
            note(side,.485,sprintf('汇入口  %d     管段  %d',sum(N.isInlet),height(Q)),ink);
            note(side,.402,sprintf('池容  %d m³',c.pool_m3),ink);
            note(side,.323,sprintf('泵额定流量  %.1f m³/s',c.pump_m3ps),ink);
            metric(side,sprintf('%d / %d',sum(isfinite(distances(digraph(Q.from,Q.to),1:25,27))),25),'具有外排路径的雨水口',teal);
        case 6
            streets(ax,V,E,[.86 .89 .90],2);
            [~,j]=max(R.assignment,[],2);
            for i=1:height(B)
                if B.unassigned(i)==0
                    plot(ax,[B.x_m(i) S.x_m(j(i))],[B.y_m(i) S.y_m(j(i))],...
                        'Color',.63+.37*palette(j(i),:),'LineWidth',.65);
                end
            end
            scatter(ax,B.x_m,B.y_m,55,palette(j,:),'filled','MarkerEdgeColor','w');
            split=sum(R.assignment>0,2)>1;
            scatter(ax,B.x_m(split),B.y_m(split),110,ink,'LineWidth',1.1);
            missed=B.unassigned>0;
            scatter(ax,B.x_m(missed),B.y_m(missed),105,'k','x','LineWidth',2);
            for k=1:4
                scatter(ax,S.x_m(k),S.y_m(k),230,palette(k,:),'s','filled');
                text(ax,S.x_m(k),S.y_m(k),string(k),'HorizontalAlignment','center','Color','w','FontWeight','bold');
            end
            header(side,'静态分配  /  人',ink);
            note(side,.849,'站点',grey); txt(side,.375,.849,'已分配',11,grey,'normal'); txt(side,.7,.849,'容量',11,grey,'normal');
            for k=1:4
                y=.766-.09*(k-1); key(side,y,palette(k,:),"S"+k);
                txt(side,.375,y,string(S.assigned(k)),12,ink,'normal');
                txt(side,.7,y,string(S.capacity(k)),12,ink,'normal');
            end
            note(side,.383,sprintf('未分配  %d 人    分流  %d 栋',sum(B.unassigned),nnz(split)),grey);
            note(side,.30,sprintf('距离上限 %.0f m 时缺 %d 人',R.previous.radius_m,sum(B.persons)-R.previous.flow),grey);
            metric(side,sprintf('%.0f m',R.radius_m),'全员可分配的最小服务半径',teal);
    end
    drawnow;
    assert(strcmp(ax.YDir,'normal'),'City:Axis','Map flipped.');
    tag=sprintf('F%02d',n);
    exportgraphics(f,fullfile(dest,[tag '.png']),'Resolution',240,'BackgroundColor','white');
    exportgraphics(f,fullfile(dest,[tag '.pdf']),'ContentType','vector','BackgroundColor','white');
    info=imfinfo(fullfile(dest,[tag '.png']));
    assert(info.Width>2000 && info.Height>1300,'City:Raster','Check export resolution.');
    reg.title(n)=titles(n); reg.source_run_id(n)=meta.run;
    reg.data_file(n)=string(meta.path)+"/city.mat"; reg.image_file(n)=string(tag)+".png";
    reg.generation_time(n)=string(datetime('now','Format','yyyy-MM-dd HH:mm:ss'));
    reg.config_hash(n)=meta.configHash; reg.plot_function(n)="drawCity";
    reg.caption(n)=caps(n); reg.status(n)="GENERATED"; reg.notes(n)="合成示例数据 | "+tag+".pdf";
    clear closed
end
writetable(reg,fullfile(dest,'figure_manifest.csv'),'Encoding','UTF-8');
end

function streets(ax,V,E,col,w)
i=[E.fromNode E.toNode]';
plot(ax,reshape(V.x_m(i),size(i)),reshape(V.y_m(i),size(i)),'Color',col,'LineWidth',w);
end
function block(ax,B,k,fill,edge)
rectangle(ax,'Position',[B.west_m(k) B.south_m(k) B.width_m(k) B.height_m(k)],...
    'FaceColor',fill,'EdgeColor',edge,'LineWidth',.6);
end
function labels(ax,x,y,col)
for j=1:numel(x)
    dy=22; if x(j)==1000, dy=-24; end
    txt(ax,min(x(j)+14,953),y(j)+dy,sprintf('%02d',j),9,col,'bold');
end
end
function txt(a,x,y,s,fs,c,w)
text(a,x,y,s,'FontSize',fs,'Color',c,'FontWeight',w,'VerticalAlignment','middle');
end
function header(a,str,col)
txt(a,.025,.95,str,15,col,'bold');
line(a,[.025 .93],[.9 .9],'Color',[.77 .83 .85]);
end
function key(a,y,col,str)
scatter(a,.05,y,85,col,'s','filled');
txt(a,.12,y,str,11,[.08 .18 .25],'normal');
end
function note(a,y,s,c)
txt(a,.025,y,s,11,c,'normal');
end
function metric(a,str,sub,c)
line(a,[.025 .93],[.236 .236],'Color',[.77 .83 .85]);
txt(a,.025,.145,str,22,c,'bold');
txt(a,.025,.052,sub,11,[.27 .36 .43],'normal');
end

