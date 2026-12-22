function drawSurface(source,dest)
%DRAWSURFACE Phase 3 maps, traces and experimental comparisons. MATLAB only.
% Regenerate from a saved run. The destination must have no old graphics.
if ~isfolder(dest), mkdir(dest); end
assert(isempty(dir(fullfile(dest,'*.png'))),'Runoff:Exists','Use a fresh graphics folder.');
meta=jsondecode(fileread(fullfile(source,'run.json')));
file=fullfile(source,'surface.mat');
assert(strcmp(shaRain(file),meta.dataHash),'Runoff:Hash','Wrong MAT file.');
D=load(file); s=D.focus; c=s.cfg; t=D.city.terrain; L=s.ledger; T=L.time_s/60;
S=D.stats; root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
reg=readtable(fullfile(root,'reports','phase2','figure_manifest.csv'),'TextType','string',...
    'Delimiter',',','ReadVariableNames',true,'VariableNamingRule','preserve');
reg.figure_id=string(compose('%02d',str2double(string(reg.figure_id))));
reg.generation_time=string(reg.generation_time);
reg.generation_time(reg.status=="NOT IMPLEMENTED")="";
ink=[.06 .17 .26]; grey=[.28 .39 .47]; cyan=[.00 .45 .45]; orange=[.81 .31 .11];
cl=[cyan;.225 .36 .68;orange];
fids=["08","09","10","11","15","16","20","B1","B2"];
titles=["最大水深与首次达峰时刻","降雨前后，积水如何变化？","坡面输水方向与等效速度","积水超过 5 cm 的时长",...
    "平均水深与局地最大水深","相同雨量下的积水面积","逐步水量平衡残差","水槽实测与阻力模型比较","单向坡流与回流修正"];
captions=["灰块为建筑，细线为道路。水深使用平方根色阶。","相同色阶与空间范围，灰块为建筑。",...
    "仅显示湿格的净出流方向，未求解动量方程。","按每步结束水深统计，灰块为建筑。",...
    "统计范围为非建筑地面，竖虚线为降雨结束。","面积按水深严格大于 0.05 m 的地面格统计。",...
    "相对误差以累计输入和 1 m³ 的较大值为分母。","实测来自 Kirstetter 等表 II，采用名义雨强。",...
    "两次运行仅改变回流规则，统一色标。"];
maxDepth=ceil(20*max(s.peak,[],'all'))/20;
for j=1:numel(fids)
    tag=fids(j); W=1200; H=740;
    if j==2, W=1400;H=590; end
    f=figure('Visible','off','Color','white','Units','pixels','Position',[5 5 W H],...
        'DefaultAxesFontName','Microsoft YaHei','DefaultTextFontName','Microsoft YaHei',...
        'DefaultTextInterpreter','none','DefaultAxesFontSize',10.5);
    closed=onCleanup(@()delete(f));
    panel=axes(f,'Position',[0 0 1 1],'Visible','off','XLim',[0 1],'YLim',[0 1]); hold(panel,'on');
    line(panel,[0 0 1 1],[0 1 1 0],'Color','white','LineWidth',.2);
    txt(panel,.039,.949,tag,19,cyan);
    txt(panel,.115,.949,titles(j),18,ink);
    badge="S04   /   合成示例数据   /   种子 24104";
    if j==6, badge="S02–S04   /   合成示例数据   /   S04 种子 24104"; end
    if j==8, badge="实验观测与模型   /   水槽对照"; end
    text(panel,.96,.946,badge,'FontSize',10.5,'Color',grey,'HorizontalAlignment','right');
    line(panel,[.04 .96],[.9 .9],'Color',[.75 .81 .84]);
    txt(panel,.04,.037,meta.run+"    /    surface.mat    /    MATLAB",9,grey);
    text(panel,.96,.037,captions(j),'FontSize',9.5,'Color',grey,'HorizontalAlignment','right');
    switch j
        case {1,9}
            A=s.peak; B=s.peakTime_s/60; lim=maxDepth;
            l1="逐格最大水深  (m)"; l2="首次达峰  (min)";
            if j==9
                old=load(fullfile(source,'downhill.mat'),'s'); A=old.s.peak; B=s.peak;
                lim=ceil(20*max(A,[],'all'))/20;
                l1=sprintf('单向坡流   /   峰值 %.3f m',max(A,[],'all'));
                l2=sprintf('允许回流   /   峰值 %.3f m',max(B,[],'all'));
            end
            pos=[.072 .222 .372 .603];
            ax=map(f,pos,t,A,lim,true);
            if j==1, roads(ax,D.city); end
            barMap(ax,pos,lim,true,'水深 (m)');
            title(ax,l1,'FontSize',13,'Color',ink);
            pos(1)=.557; isDepth=j==9; unit='水深 (m)';
            if ~isDepth, lim=c.end_s/60; unit='时刻 (min)'; end
            ax=map(f,pos,t,B,lim,isDepth);
            if j==1, roads(ax,D.city); end
            barMap(ax,pos,lim,isDepth,unit); title(ax,l2,'FontSize',13,'Color',ink);
        case 2
            names=["雨前","雨强峰值","降雨结束","退水阶段"];
            for i=1:4
                when=c.snapshot_min(i); a=s.frames(:,:,s.frameTimes==when*60);
                pos=[.059+(i-1)*.239 .265 .186 .441];
                ax=map(f,pos,t,a,maxDepth,true);
                title(ax,sprintf('%s   /   %d min',names(i),when),'FontSize',12,'Color',ink);
                txt(panel,pos(1),.823,sprintf('最大 %.3f m    ·    超阈值 %.2f ha',max(a,[],'all'),nnz(a>c.threshold_m)*t.dx*t.dy/1e4),10,cyan);
            end
            cb=colorbar(ax,'southoutside'); cb.Position=[.32 .112 .45 .021]; ax.Position=pos;
            ticksDepth(cb,maxDepth); txt(panel,.12,.123,'水深 (m)   /   平方根色阶',10,ink);
        case {3,4}
            pos=[.073 .216 .384 .623];
            if j==3
                a=s.frames(:,:,s.frameTimes==c.vector_min*60);
                ax=map(f,pos,t,a,maxDepth,true); barMap(ax,pos,maxDepth,true,'水深 (m)');
                [X,Y]=meshgrid(t.xCenters,t.yCenters); v=hypot(s.u,s.v);
                pick=false(size(v)); pick(4:7:end,4:7:end)=true;
                pick=pick & a>c.wet_m & v>=.04;
                % Shaft length scales with sqrt(speed); add a visible triangular tip.
                len=54*sqrt(v(pick)/max(v(pick)));
                dx=s.u(pick)./v(pick); dy=s.v(pick)./v(pick);
                x0=X(pick)-dx.*len/2; y0=Y(pick)-dy.*len/2;
                x1=x0+dx.*len; y1=y0+dy.*len;
                quiver(ax,x0,y0,dx.*len,dy.*len,0,'Color',ink,'LineWidth',1.3,'ShowArrowHead','off');
                head=min(len*.58,12);
                patch(ax,[x1 x1-head.*(dx+.5*dy) x1-head.*(dx-.5*dy)]',...
                    [y1 y1-head.*(dy-.5*dx) y1-head.*(dy+.5*dx)]',ink,'EdgeColor','none');
                txt(panel,.548,.793,sprintf('第 %d 分钟   /   雨峰后',c.vector_min),15,ink);
                txt(panel,.548,.67,sprintf('%.3f m/s',max(v,[],'all')),21,cyan);
                txt(panel,.548,.602,'全域最大等效速度',11,grey);
                txt(panel,.548,.48,sprintf('每隔 70 m 取样，共 %d 支箭头',nnz(pick)),11,ink);
                txt(panel,.548,.411,'水深大于 0.1 mm 且速度不低于 0.04 m/s',10,grey);
                txt(panel,.548,.34,sprintf('箭长正比于速度平方根，0.5 m/s 对应 %.1f m',54*sqrt(.5/max(v(pick)))),10,grey);
                txt(panel,.548,.237,'灰块为建筑，底图为平方根水深色阶。',10,grey);
            else
                ax=map(f,pos,t,s.duration_s/60,c.end_s/60,false);
                barMap(ax,pos,c.end_s/60,false,'持续时间 (min)');
                txt(panel,.55,.801,'按持续时间统计面积',14,ink);
                bins=[1 15 30 60 90]; area=zeros(size(bins));
                for i=1:numel(bins)
                    area(i)=nnz(s.duration_s>=bins(i)*60)*t.dx*t.dy/1e4;
                end
                bb=axes(f,'Position',[.581 .272 .34 .425]);
                barh(bb,area,.54,'FaceColor',cyan,'EdgeColor','none');
                set(bb,'YDir','reverse','YTick',1:5,'YTickLabel',compose('%d min',bins),'Box','off','TickDir','out');
                xlim(bb,[0 max(area)*1.28]); xlabel(bb,'累计时长达到该值的面积 (ha)');
                for k=1:5, text(bb,area(k)+max(area)*.03,k,sprintf('%.2f',area(k)),'Color',ink); end
                txt(panel,.55,.142,'各档包含更长时段，面积不能相加。',10,grey);
            end
        case {5,7}
            if j==5
                series=[L.mean_m L.max_m]; names=["平均水深 (m)","最大水深 (m)"];
            else
                series=[L.absError_m3 L.relative*100]; names=["绝对残差 (m³)","相对残差 (%)"];
            end
            for k=1:2
                ax=trace(f,[.098 .55-.38*(k-1) .573 .266],ink);
                y=series(:,k); [pk,idx]=max(y);
                if j==7
                    scale=10^floor(log10(max(pk,realmin)));
                    plot(ax,T,y/scale,'Color',cl(k,:),'LineWidth',.9);
                    ylabel(ax,sprintf('%s  /  %.0e',names(k),scale));
                    txt(panel,.729,.738-.38*(k-1),sprintf('最大   %.3e',pk),12,cl(k,:));
                    txt(panel,.729,.664-.38*(k-1),sprintf('终值   %.3e',y(end)),11,ink);
                    txt(panel,.729,.593-.38*(k-1),sprintf('最大值时刻   %.2f min',T(idx)),10,grey);
                else
                    plot(ax,T,y,'Color',cl(k,:),'LineWidth',2.2);
                    xline(ax,60,'--','Color',grey); scatter(ax,T(idx),pk,48,orange,'filled');
                    ylabel(ax,names(k));
                    txt(panel,.729,.74-.38*(k-1),sprintf('%.4f m',pk),18,cl(k,:));
                    txt(panel,.729,.66-.38*(k-1),sprintf('峰值时刻   %.2f min',T(idx)),11,ink);
                    txt(panel,.729,.59-.38*(k-1),sprintf('终值   %.4f m',y(end)),10,grey);
                end
                yl=ylim(ax); ylim(ax,[0 1.07*yl(2)]); xlim(ax,[0 T(end)]); xticks(ax,0:15:T(end));
                if k==2, xlabel(ax,'时间 (min)'); end
            end
        case 6
            ax=trace(f,[.092 .172 .57 .646],ink); order=["S02","S03","S04"];
            names=["均匀单峰","均匀双峰","移动单峰"]; styles={'-','--','-.'};
            for i=1:3
                tmp=load(fullfile(source,order(i)+".mat"),'s'); ledger=tmp.s.ledger;
                plot(ax,ledger.time_s/60,ledger.area_m2/1e4,styles{i},'LineWidth',1.9,'Color',cl(i,:));
                row=S(S.caseID==order(i),:); yy=.798-(i-1)*.201;
                line(panel,[.713 .756],[yy yy],'Color',cl(i,:),'LineWidth',2,'LineStyle',styles{i});
                txt(panel,.77,yy,order(i)+"  "+names(i),12,ink);
                txt(panel,.713,yy-.075,sprintf('峰值 %.2f ha    /    %.2f min',row.maxArea_m2/1e4,row.maxArea_s/60),10.5,cl(i,:));
                txt(panel,.713,yy-.13,sprintf('终值 %.2f ha',row.endArea_m2/1e4),10,grey);
            end
            xlabel(ax,'时间 (min)'); ylabel(ax,'超阈值面积 (ha)');
            xlim(ax,[0 120]); xticks(ax,0:15:120); ylim(ax,[0 10]);
            txt(panel,.713,.164,'各场景累计 30 mm，历时 60 min。',10,grey);
        case 8
            a=D.flume(~D.flume.effective,:);
            M=a(a.model=="Manning",:); P=a(a.model=="Composite",:);
            obs=P.obs10_s;
            ax=trace(f,[.09 .205 .56 .615],ink);
            b=bar(ax,[obs M.model10_s P.model10_s],.83,'EdgeColor','none');
            for k=1:3, b(k).FaceColor=cl(k,:); end
            set(ax,'XTick',1:3,'XTickLabel',{'25  /  2%','25  /  5%','50  /  2%'});
            xlabel(ax,'名义雨强 (mm/h)  /  床坡'); ylabel(ax,'达到稳态流量 10% 的时间 (s)');
            ylim(ax,[0 65]);
            legend(ax,{'实验','Manning','复合阻力'},'NumColumns',3,'Location','north','Box','off');
            txt(panel,.711,.773,'起涨时间平均绝对误差',12,ink);
            txt(panel,.711,.658,sprintf('%.2f s',mean(abs(M.error_s))),21,cl(2,:));
            txt(panel,.711,.59,'Manning',11,grey);
            txt(panel,.711,.465,sprintf('%.2f s',mean(abs(P.error_s))),21,cl(3,:));
            txt(panel,.711,.397,'复合阻力',11,grey);
            txt(panel,.711,.257,'仅三组实验，稳态流量仍偏高。',10,ink);
    end
    drawnow;
    exportgraphics(f,fullfile(dest,"F"+tag+".png"),'Resolution',240,'BackgroundColor','white');
    exportgraphics(f,fullfile(dest,"F"+tag+".pdf"),'ContentType','vector','BackgroundColor','white');
    clear closed
    n=str2double(tag);
    if isnan(n)
        n=height(reg)+1; reg(n,:)=reg(8,:); reg.figure_id(n)=tag;
        reg.implementation(n)=titles(j); reg.acceptance(n)=captions(j);
    end
    reg.title(n)=titles(j); reg.source_run_id(n)=meta.run;
    reg.data_file(n)=string(meta.path)+"/surface.mat";
    if j==6, reg.data_file(n)=reg.data_file(n)+" | S02.mat | S03.mat | S04.mat"; end
    if j==9, reg.data_file(n)=reg.data_file(n)+" | downhill.mat"; end
    reg.image_file(n)="F"+tag+".png"; reg.plot_function(n)="drawSurface";
    reg.config_hash(n)=meta.configHash;reg.caption(n)=captions(j);
    reg.notes(n)=badge+" | F"+tag+".pdf";reg.status(n)="GENERATED";
    reg.generation_time(n)=string(datetime('now','Format','yyyy-MM-dd HH:mm:ss'));
end
writetable(reg(1:62,:),fullfile(dest,'figure_manifest.csv'),'Encoding','UTF-8');
writetable(reg(63:end,:),fullfile(dest,'supplement.csv'),'Encoding','UTF-8');
end

function ax=map(f,pos,t,a,lim,depth)
ax=axes(f,'Position',pos,'Color',[.78 .80 .82]); hold(ax,'on');
if depth
    a=sqrt(a); lim=sqrt(lim);
    pal=[.97 .985 .99;.78 .92 .91;.32 .73 .76;.04 .48 .62;.09 .27 .48;.17 .10 .33];
else
    pal=[.99 .98 .92;.98 .83 .52;.96 .57 .28;.79 .29 .19;.45 .13 .27;.19 .10 .25];
end
im=imagesc(ax,t.xCenters,t.yCenters,a); im.AlphaData=double(~t.buildingMask);
colormap(ax,interp1(linspace(0,1,size(pal,1)),pal,linspace(0,1,256)));
clim(ax,[0 lim]); set(ax,'YDir','normal','DataAspectRatio',[1 1 1],'XLim',[0 1000],...
    'YLim',[0 1000],'XTick',0:500:1000,'YTick',0:500:1000,'TickDir','out','Layer','top','Box','on');
xlabel(ax,'东向 x (m)'); ylabel(ax,'北向 y (m)');
end
function roads(ax,city)
V=city.nodes; ids=[city.roads.fromNode city.roads.toNode]';
plot(ax,reshape(V.x_m(ids),size(ids)),reshape(V.y_m(ids),size(ids)),'Color',[.49 .56 .6],'LineWidth',.45);
end
function barMap(ax,pos,lim,depth,unit)
cb=colorbar(ax,'southoutside'); cb.Position=[pos(1) .124 pos(3) .019]; ax.Position=pos;
if depth, ticksDepth(cb,lim); else, cb.Ticks=0:20:lim; end
cb.Label.String=unit; cb.FontSize=9;
end
function ticksDepth(cb,lim)
d=[0 .01 .05 .1 .2 .4 .6 .8 1]; d=d(d<=lim*.9); d=[d lim];
cb.Ticks=sqrt(d); cb.TickLabels=compose('%.2f',d);
end
function ax=trace(f,pos,ink)
ax=axes(f,'Position',pos,'YGrid','on','TickDir','out','Box','off','GridAlpha',.14,'XColor',ink,'YColor',ink);
hold(ax,'on');
end
function txt(a,x,y,str,n,col)
w='normal'; if n>=12, w='bold'; end
text(a,x,y,str,'FontSize',n,'Color',col,'FontWeight',w,'VerticalAlignment','middle');
end

