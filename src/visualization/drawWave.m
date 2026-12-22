function drawWave(source,dest)
%DRAWWAVE Offline Phase 4 figures. All panels use stored MATLAB run data.
if ~isfolder(dest), mkdir(dest); end
assert(isempty(dir(fullfile(dest,'*.png'))),'Wave:Folder','Use a fresh graphics directory.');
meta=jsondecode(fileread(fullfile(source,'run.json')));
assert(strcmp(shaRain(fullfile(source,'wave.mat')),meta.dataHash) && ...
    strcmp(shaRain(fullfile(source,'bench.mat')),meta.benchHash),'Wave:Graph','Unexpected source.');
D=load(fullfile(source,'wave.mat')); B=load(fullfile(source,'bench.mat'));
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
reg=readtable(fullfile(root,'reports','phase3','figure_manifest.csv'),'TextType','string',...
    'Delimiter',',','VariableNamingRule','preserve');
reg.figure_id=string(compose('%02d',str2double(string(reg.figure_id))));
reg.generation_time=string(reg.generation_time); reg.generation_time(reg.status=="NOT IMPLEMENTED")="";
ids=["10","60","61","C1","C2","C3"];
titles=["水面坡度驱动的二维流场","时间步长对结果与耗时的影响","移动湿润前沿的网格检验",...
    "平地水膜的最大单格误差","两套模型的峰深与累计外排","城市地形加密后的局部差异"];
caps=["水深采用平方根色阶。箭长正比于速度平方根，灰块为建筑。",...
    "误差取相对 1 s 结果的绝对差。耗时为单次计时。",...
    "固定区域、初值及边界。相对误差为全域水深绝对误差积分除以解析水量。",...
    "左侧取最细网格中心行，右侧统计全域最大绝对误差。",...
    "同一场移动暴雨，降雨在第 60 分钟结束。两组均未启用管网。",...
    "右图先将 5 m 水深按面积平均至 10 m，再减去 10 m 结果。灰块为建筑。"];
ink=[.075 .16 .24]; grey=[.28 .38 .47]; teal=[0 .42 .45]; orange=[.83 .31 .095]; blue=[.20 .32 .68];
s=D.focus; t=D.t; S=D.S; G=D.G; O=D.G0;
for j=1:numel(ids)
    tag=ids(j);
    f=figure('Visible','off','Color','w','Position',[10 10 1200 680],'Units','pixels',...
        'DefaultAxesFontName','Microsoft YaHei','DefaultTextFontName','Microsoft YaHei',...
        'DefaultTextInterpreter','none','DefaultAxesFontSize',11);
    guard=onCleanup(@()delete(f));
    panel=axes(f,'Position',[0 0 1 1],'Visible','off','XLim',[0 1],'YLim',[0 1]); hold(panel,'on');
    line(panel,[0 1 1 0],[0 1 0 1],'Color','w');
    label(panel,.04,.942,tag,20,teal); label(panel,.11,.942,titles(j),18,ink);
    badge="S04   /   合成示例数据   /   种子 24104";
    if ismember(j,[3 4]), badge="D01   /   合成示例数据   /   解析基准"; end
    text(panel,.96,.941,badge,'HorizontalAlignment','right','Color',grey,'FontSize',11);
    line(panel,[.04 .96],[.894 .894],'Color',[.74 .8 .82]);
    dat="wave.mat"; if j==4, dat="bench.mat"; end
    label(panel,.04,.044,string(meta.run)+"   /   "+dat+"   /   MATLAB",9,grey);
    text(panel,.96,.044,caps(j),'HorizontalAlignment','right','VerticalAlignment','middle','Color',grey,'FontSize',9.5);
    if ismember(j,[2 3 4 5])
        ax=graphAxes(f,[.092 .202 .373 .574],ink);
        bx=graphAxes(f,[.583 .202 .373 .574],ink);
    end
    switch j
        case 1
            h=s.frames(:,:,s.frameTimes==2160); u=s.vector.u; v=s.vector.v;
            [X,Y]=meshgrid(t.xCenters,t.yCenters);
            speed=hypot(u,v); cut=.035; lim=ceil(max(h,[],'all')*10)/10;
            for k=1:2
                pos=[.095+.458*(k-1) .243 .332 .551];
                a=water(f,pos,t,h,lim,false);
                if k==1
                    box=[0 1000]; step=7; start=4; scale=62;
                    rectangle(a,'Position',[350 350 300 300],'EdgeColor',orange,'LineWidth',1.3);
                    title(a,'全域  /  第 36 分钟','Color',ink);
                else
                    box=[350 650]; step=2; start=2; scale=18.6;
                    title(a,'中央通道  /  局部放大','Color',ink);
                end
                xlim(a,box); ylim(a,box); xticks(a,linspace(box(1),box(2),5)); yticks(a,linspace(box(1),box(2),5));
                pick=false(size(h)); pick(start:step:end,start:step:end)=true;
                pick=pick & speed>=cut & h>s.cfg.wet_m & X>box(1)+scale/2 & X<box(2)-scale/2 & ...
                    Y>box(1)+scale/2 & Y<box(2)-scale/2;
                len=scale*sqrt(speed(pick)); dx=u(pick)./speed(pick); dy=v(pick)./speed(pick);
                arrows(a,X(pick),Y(pick),dx,dy,len,scale,ink);
            end
            ticks=[0 .01 .05 .1 .2 .3 .4]; ticks=[ticks(ticks<lim*.9),lim];
            strip(f,[.105 .126 .312 .018],palette(false),sqrt(ticks/lim),ticks);
            label(panel,.436,.135,'水深 (m)',10,grey);
            for k=1:2
                ref=[.25 1]; x=.596+.18*(k-1); len=.551*680/1200*.062*sqrt(ref(k));
                arrows(panel,x,.135,1,0,len,.023,ink);
                label(panel,x+.025,.135,sprintf('%.2f m/s',ref(k)),11,ink);
            end
        case 2
            a=sortrows(S(1:3,:),'step_s'); x=a.step_s;
            y=100*abs([a.peak_m a.out_m3]./[a.peak_m(1) a.out_m3(1)]-1);
            curve(ax,x,y(:,1),teal,'-o'); curve(ax,x,y(:,2),orange,'--s');
            legend(ax,{'最大水深','累计外排'},'Location','northwest','Box','off');
            xlabel(ax,'时间步长 (s)'); ylabel(ax,'相对差异 (%)'); title(ax,'同一 10 m 网格');
            bar(bx,x,a.runtime_s,.55,'FaceColor',blue,'EdgeColor','none');
            xlabel(bx,'时间步长 (s)'); ylabel(bx,'求解耗时 (s)'); title(bx,'两小时事件的计算代价');
            for r=[ax bx], xticks(r,x); xlim(r,[.45 4.55]); end
            ylim(ax,[0 max(y,[],'all')*1.15]); ylim(bx,[0 max(a.runtime_s)*1.16]);
            for i=1:3
                text(bx,x(i),a.runtime_s(i)+max(a.runtime_s)*.055,sprintf('%.2f',a.runtime_s(i)),...
                    'HorizontalAlignment','center','Color',blue,'FontSize',11);
            end
        case 3
            x=G.dx_m*100;
            curve(ax,x,100*O.relL1,orange,'--s'); curve(ax,x,100*G.relL1,teal,'-o');
            xlabel(ax,'网格边长 (cm)'); ylabel(ax,'全域相对误差 (%)'); title(ax,'对照圆形水膜解析解');
            legend(ax,{'供水侧取值','四次方差分'},'Location','northwest','Box','off');
            curve(bx,x,G.runtime_s,blue,'-o');
            xlabel(bx,'网格边长 (cm)'); ylabel(bx,'求解耗时 (s)'); title(bx,'四次方差分  /  同一物理区域');
            for r=[ax bx], xticks(r,sort(x)); xlim(r,[0 21]); end
            ylim(ax,[0 11]); ylim(bx,[0 1.15*max(G.runtime_s)]);
        case 4
            d=B.disks{end}; e=B.original{end}; i=numel(d.x)/2;
            plot(ax,d.x,1000*d.exact(i,:),'Color',ink,'LineWidth',2.8);
            plot(ax,d.x,1000*e.s.frames(i,:,end),'--','Color',orange,'LineWidth',2.1);
            plot(ax,d.x,1000*d.s.frames(i,:,end),':','Color',teal,'LineWidth',2.5);
            xlim(ax,[.85 1.30]); ylim(ax,[0 .34]); title(ax,'湿干交界  /  正向半径局部');
            legend(ax,{'解析格均值','供水侧取值','四次方差分'},'Location','northeast','Box','off');
            xlabel(ax,'东向坐标 x (m)'); ylabel(ax,'水深 (mm)');
            x=100*G.dx_m;
            curve(bx,x,O.linf_m*1e6,orange,'--s'); curve(bx,x,G.linf_m*1e6,teal,'-o');
            title(bx,'最大单格误差随网格的变化'); xticks(bx,sort(x)); xlim(bx,[0 21]); ylim(bx,[0 80]);
            xlabel(bx,'网格边长 (cm)'); ylabel(bx,'最大绝对误差 (μm)');
            legend(bx,{'供水侧取值','四次方差分'},'Location','west','Box','off');
        case 5
            a=D.previous.ledger; b=s.ledger;
            for r=[ax bx]
                if r==ax
                    y1=a.max_m; y2=b.max_m; title(r,'局部最大水深'); ylabel(r,'最大水深 (m)');
                else
                    y1=a.out_m3; y2=b.out_m3; title(r,'南界出口累计排出量'); ylabel(r,'体积 (m³)');
                end
                plot(r,a.time_s/60,y1,'--','Color',orange,'LineWidth',2.4);
                plot(r,b.time_s/60,y2,'Color',teal,'LineWidth',1.9);
                xline(r,60,':','Color',grey,'HandleVisibility','off');
                xlim(r,[0 120]); xticks(r,0:20:120); ylim(r,[0 1.1*max([y1;y2])]); xlabel(r,'时间 (min)');
                legend(r,{'简化汇流','扩散波'},'Location','northwest','Box','off');
            end
        case 6
            H=D.fine.frames(:,:,end); a=s.frames(:,:,end);
            h=(H(1:2:end,1:2:end)+H(2:2:end,1:2:end)+H(1:2:end,2:2:end)+H(2:2:end,2:2:end))/4;
            delta=100*(h-a); limit=ceil(max(abs(delta),[],'all'));
            ax=water(f,[.095 .243 .332 .551],t,a,.5,false);
            bx=water(f,[.553 .243 .332 .551],t,delta,limit,true);
            title(ax,'10 m 基准水深  /  120 min'); title(bx,'细网格减基准  /  120 min');
            tk=[0 .01 .05 .1 .2 .35 .5]; strip(f,[.10 .126 .29 .018],palette(false),sqrt(tk/.5),tk);
            label(panel,.409,.135,'水深 (m)',10,grey);
            strip(f,[.56 .126 .29 .018],palette(true),0:.25:1,linspace(-limit,limit,5));
            label(panel,.87,.135,'差值 (cm)',10,grey);
    end
    drawnow;
    exportgraphics(f,fullfile(dest,"F"+tag+".png"),'Resolution',240,'BackgroundColor','white');
    exportgraphics(f,fullfile(dest,"F"+tag+".pdf"),'ContentType','vector','BackgroundColor','white');
    clear guard
    k=str2double(tag);
    if isnan(k)
        k=height(reg)+1; reg(k,:)=reg(10,:); reg.figure_id(k)=tag;
        reg.implementation(k)=titles(j); reg.acceptance(k)=caps(j);
    end
    reg.title(k)=titles(j); reg.source_run_id(k)=meta.run;
    reg.data_file(k)=string(meta.path)+"/"+dat; reg.image_file(k)="F"+tag+".png";
    reg.notes(k)=badge+" | F"+tag+".pdf"; reg.config_hash(k)=meta.configHash;
    reg.generation_time(k)=string(datetime('now','Format','yyyy-MM-dd HH:mm:ss'));
    reg.caption(k)=caps(j); reg.status(k)="GENERATED"; reg.plot_function(k)="drawWave";
end
writetable(reg(1:62,:),fullfile(dest,'figure_manifest.csv'),'Encoding','UTF-8');
writetable(reg(63:end,:),fullfile(dest,'supplement.csv'),'Encoding','UTF-8');
end

function a=graphAxes(f,pos,ink)
a=axes(f,'Position',pos,'XColor',ink,'YColor',ink,'YGrid','on','GridAlpha',.16,'TickDir','out');
hold(a,'on');
end
function curve(a,x,y,color,style)
plot(a,x,y,style,'LineWidth',2.2,'MarkerSize',7,'Color',color,'MarkerFaceColor','w');
end
function label(a,x,y,str,n,c)
weight='normal'; if n>=12, weight='bold'; end
text(a,x,y,str,'Color',c,'FontSize',n,'FontWeight',weight,'VerticalAlignment','middle');
end
function a=water(f,pos,t,h,lim,signed)
a=axes(f,'Position',pos,'Color',[.79 .81 .83]); hold(a,'on');
if signed, cl=[-lim lim]; else, h=sqrt(h); cl=[0 sqrt(lim)]; end
im=imagesc(a,t.xCenters,t.yCenters,h); im.AlphaData=double(~t.buildingMask);
colormap(a,palette(signed)); clim(a,cl);
set(a,'YDir','normal','Layer','top','Box','on','DataAspectRatio',[1 1 1],...
    'XLim',[0 1000],'YLim',[0 1000],'XTick',0:250:1000,'YTick',0:250:1000,'TickDir','out');
xlabel(a,'东向 x (m)'); ylabel(a,'北向 y (m)');
end
function P=palette(signed)
if signed
    p=[.1 .26 .58;.27 .65 .78;.98 .98 .95;.96 .61 .32;.65 .14 .13];
else
    p=[.97 .985 .99;.78 .92 .91;.32 .73 .76;.04 .48 .62;.09 .27 .48;.17 .10 .33];
end
P=interp1(linspace(0,1,size(p,1)),p,linspace(0,1,256));
end
function strip(f,pos,pal,x,tick)
a=axes(f,'Position',pos); imagesc(a,[0 1],[0 1],repmat(1:256,2,1));
colormap(a,pal); set(a,'YTick',[],'XTick',x,'XTickLabel',compose('%.3g',tick),...
    'FontSize',9,'TickDir','out','Layer','top','Box','on');
end
function arrows(a,x,y,dx,dy,len,scale,c)
x0=x-len.*dx/2; y0=y-len.*dy/2;
quiver(a,x0,y0,len.*dx,len.*dy,0,'ShowArrowHead','off','Color',c,'LineWidth',1.25);
tip=min(.63*len,.28*scale);
xx=x+len.*dx/2; yy=y+len.*dy/2;
patch(a,[xx xx-tip.*dx+.5*tip.*dy xx-tip.*dx-.5*tip.*dy]',...
    [yy yy-tip.*dy-.5*tip.*dx yy-tip.*dy+.5*tip.*dx]',c,'EdgeColor','none');
end

