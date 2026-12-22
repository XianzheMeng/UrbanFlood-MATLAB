function drawRain(source,dest)
%DRAWRAIN Recreate Figures 07, 13, 14 and the observational supplement.
% Inputs are the run folder and a fresh output folder. Uses no UI or network.
if ~isfolder(dest), mkdir(dest); end
assert(isempty(dir(fullfile(dest,'F*'))),'Rain:Overwrite','Choose an empty plot destination.');
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
meta=jsondecode(fileread(fullfile(source,'run.json')));
data=fullfile(source,'rain.mat');
assert(strcmp(shaRain(data),meta.dataHash),'Rain:Source','Data checksum mismatch.');
tmp=load(data,'result'); a=tmp.result; c=a.config;
reg=readtable(fullfile(root,'reports','phase1','figure_manifest.csv'),'TextType','string',...
    'ReadVariableNames',true,'Delimiter',',','VariableNamingRule','preserve');
reg.figure_id=compose('%02d',str2double(string(reg.figure_id)));
numbers=[7 13 14]; tags=["F07" "F13" "F14" "F14b"];
titles=["移动雨团的空间分布","四种降雨过程的峰值与历时","累计雨量与到达时间","短时峰值与小时平均的差异"];
notes=["统一色标，格心坐标以西南角为原点。","S04 与 S02 的面平均雨强重合。",...
    "同总量的事件在中途可以有不同的累计雨量。","五分钟量乘 12 换算为等效时雨强，两个时标按 UTC 对齐。"];
ink=[.075 .17 .26]; grey=[.29 .39 .47]; teal=[.02 .44 .44]; rust=[.80 .28 .10];
blue=[.15 .34 .65]; plum=[.48 .27 .53]; cols=[teal;blue;rust;blue;plum];
for j=1:4
    wh=[1200 770]; if j==1, wh=[1360 630]; end
    f=figure('Visible','off','Color','white','Units','pixels','Position',[15 15 wh],...
        'DefaultAxesFontName','Microsoft YaHei','DefaultTextFontName','Microsoft YaHei',...
        'DefaultAxesFontSize',11,'DefaultTextInterpreter','none');
    closeFig=onCleanup(@()delete(f));
    top=axes(f,'Position',[0 0 1 1],'XLim',[0 1],'YLim',[0 1],'Visible','off'); hold(top,'on');
    line(top,[0 0 1 1],[0 1 1 0],'Color','white','LineWidth',0.1);
    label(top,.044,.942,extractAfter(tags(j),1),19,teal,'bold');
    label(top,.128,.942,titles(j),19,ink,'bold');
    badge="合成示例数据    /    C01";
    if j==4, badge="NOAA USCRN    /    实测记录    /    UTC"; end
    text(top,.956,.942,badge,'Color',grey,'FontSize',11,'HorizontalAlignment','right');
    line(top,[.044 .956],[.893 .893],'Color',[.73 .81 .84]);
    label(top,.044,.038,meta.run+"    /    rain.mat    /    MATLAB",9,grey,'normal');
    text(top,.956,.038,notes(j),'FontSize',10,'Color',grey,'HorizontalAlignment','right');
    switch j
        case 1
            storm=a.fields{a.spatialIndex};
            label(top,.044,.829,sprintf('S04     /     种子 %d     /     60 min     /     全域累计  %.1f mm',storm.spec.seed,storm.p.total_mm),12,ink,'normal');
            label(top,.686,.829,'各时刻标出面平均值与单格最大值',11,grey,'normal');
            colors=[.94 .97 .98;.65 .86 .89;.19 .67 .71;.03 .45 .56;.11 .27 .47;.15 .12 .31];
            colormap(f,interp1(linspace(0,1,6),colors,linspace(0,1,256)));
            lim=10*ceil(max(a.maps,[],'all')/10);
            for k=1:4
                left=.061+.238*(k-1);
                ax=axes(f,'Position',[left .255 .183 .395]);
                imagesc(ax,storm.x,storm.y,a.maps(:,:,k),[0 lim]);
                set(ax,'YDir','normal','DataAspectRatio',[1 1 1],'XLim',[0 1000],'YLim',[0 1000],...
                    'XTick',0:500:1000,'YTick',0:500:1000,'TickDir','out','FontSize',10,'Layer','top','Box','on');
                xlabel(ax,'东向 x (m)'); if k==1, ylabel(ax,'北向 y (m)'); end
                title(ax,sprintf('%d min',a.snapshots.min(k)),'Color',ink,'FontSize',13);
                label(top,left,.761,sprintf('均值 %.1f    /    最大 %.1f',a.snapshots.mean_mmph(k),a.snapshots.max_mmph(k)),10.4,teal,'bold');
                assert(strcmp(ax.YDir,'normal') && isequal(ax.CLim,[0 lim]));
            end
            pos=ax.Position;
            cb=colorbar(ax,'southoutside'); cb.Position=[.295 .111 .53 .021]; cb.FontSize=10;
            ax.Position=pos; label(top,.15,.12,'雨强 (mm/h)',11,ink,'normal');
        case 2
            order=[1 2 3 5]; st=a.stats;
            for k=1:4
                i=order(k); x=.089+mod(k-1,2)*.469; y=.563-floor((k-1)/2)*.396;
                ax=baseAxes(f,[x y .372 .226],ink);
                p=a.fields{i}.p;
                xx=[reshape([p.a';p.b'],[],1);p.b(end);c.clock.duration_s]/60;
                yy=[reshape([p.left';p.right'],[],1);0;0];
                plot(ax,xx,yy,'Color',cols(i,:),'LineWidth',2.6);
                scatter(ax,p.peak_s/60,p.peak_mmph*ones(size(p.peak_s)),45,cols(i,:),'filled','MarkerEdgeColor','white');
                xlim(ax,[0 c.clock.duration_s/60]); ylim(ax,[0 85]); xticks(ax,0:20:120);
                yticks(ax,0:20:80); ylabel(ax,'雨强 (mm/h)'); xlabel(ax,'时间 (min)');
                label(top,x,y+.278,st.id(i)+"   "+st.description(i),12.5,ink,'bold');
                text(top,x+.372,y+.278,sprintf('%g mm/h   @   %s min',p.peak_mmph,st.peakOnsets_min(i)),...
                    'Color',cols(i,:),'FontWeight','bold','FontSize',10,'HorizontalAlignment','right');
            end
            label(top,.087,.083,'圆点标出峰值首次出现时刻或各独立峰顶。均匀雨型为确定性输入。',10,grey,'normal');
        case 3
            ax=baseAxes(f,[.09 .184 .558 .621],ink);
            hold(ax,'on'); st=a.stats;
            for i=[1 5 2 3]
                b=a.curves(a.curves.id==st.id(i),:);
                style='-'; if i==3, style='--'; end
                plot(ax,b.time_min,b.depth_mm,style,'LineWidth',2.5,'Color',cols(i,:));
            end
            xlabel(ax,'时间 (min)'); ylabel(ax,'累计雨量 (mm)');
            xlim(ax,[0 120]); ylim(ax,[0 85]); xticks(ax,0:15:120);
            label(top,.701,.805,'事件终值  /  mm',13,ink,'bold');
            keys=["S01  恒定","S02 / S04  单峰","S03  双峰","S05  分段"];
            order=[1 2 3 5];
            for k=1:4
                i=order(k); y=.714-.085*(k-1);
                style='-'; if i==3, style='--'; end
                line(top,[.701 .737],[y y],'LineStyle',style,'LineWidth',2.4,'Color',cols(i,:));
                label(top,.747,y,keys(k),10.5,ink,'normal');
                text(top,.951,y,sprintf('%.1f',st.total_mm(i)),'FontSize',11,'Color',ink,...
                    'HorizontalAlignment','right','FontWeight','bold');
            end
            line(top,[.701 .95],[.412 .412],'Color',[.77 .83 .85]);
            b=a.curves; t=b.time_min(b.id=="S02");
            diff_mm=b.depth_mm(b.id=="S02")-b.depth_mm(b.id=="S03");
            [mx,q]=max(abs(diff_mm));
            label(top,.701,.346,'单峰与双峰的累计差',11,grey,'normal');
            label(top,.701,.265,sprintf('%.2f mm',mx),22,teal,'bold');
            label(top,.701,.189,sprintf('采样最大绝对差出现在 %.2f min',t(q)),10,ink,'normal');
            label(top,.09,.082,sprintf('S04 种子 %d    /    面均累计雨量与 S02 重合    /    曲线采样间隔 %d s',c.scenarios(4).seed,c.clock.sample_s),10,grey,'normal');
        case 4
            label(top,.087,.841,sprintf('起点 %s UTC    /    共 %d h    /    每组按小时结束时刻对齐',c.compare.startUTC,c.compare.hours),11,ink,'normal');
            for k=1:2
                ax=baseAxes(f,[.089 .535-(k-1)*.355 .61 .24],ink);
                rows=a.pairs(a.pairs.WBAN==a.gauges.WBAN(k),:);
                hours=(1:height(rows))';
                x=hours-.5;
                bar(ax,x,rows.peak5min_mmph,.84,'FaceColor',[.49 .77 .80],'EdgeColor','none');
                plot(ax,x,rows.hourly_mm,'-','Color',ink,'LineWidth',1.6);
                xlim(ax,[0 c.compare.hours]); ylim(ax,[0 155]); xticks(ax,0:6:c.compare.hours); yticks(ax,0:50:150);
                ylabel(ax,'雨强 (mm/h)'); if k==2, xlabel(ax,'距起点时间 (h)'); end
                y=.747-(k-1)*.355;
                label(top,.746,y,sprintf('站号  %d',a.gauges.WBAN(k)),12,ink,'bold');
                label(top,.746,y-.067,sprintf('五分钟峰值    %.1f',max(rows.peak5min_mmph)),11,teal,'bold');
                label(top,.746,y-.125,sprintf('小时峰值       %.1f',max(rows.hourly_mm)),11,ink,'normal');
                label(top,.746,y-.185,sprintf('累计雨量       %.1f mm',sum(rows.hourly_mm)),11,grey,'normal');
            end
            label(top,.09,.083,'青柱  每小时内最大的五分钟等效雨强      /      深线  小时平均雨强      /      图元位于小时区间中心',10,grey,'normal');
    end
    drawnow;
    exportgraphics(f,fullfile(dest,tags(j)+".png"),'Resolution',240,'BackgroundColor','white');
    exportgraphics(f,fullfile(dest,tags(j)+".pdf"),'ContentType','vector','BackgroundColor','white');
    if j<4
        n=numbers(j); reg.title(n)=titles(j); reg.source_run_id(n)=meta.run;
        reg.data_file(n)=string(meta.path)+"/rain.mat"; reg.image_file(n)=tags(j)+".png";
        reg.generation_time(n)=string(datetime('now','Format','yyyy-MM-dd HH:mm:ss'));
        reg.config_hash(n)=meta.configHash; reg.plot_function(n)="drawRain";
        reg.caption(n)=notes(j); reg.status(n)="GENERATED"; reg.notes(n)="合成示例数据 | "+tags(j)+".pdf";
    else
        extra=reg(14,:); extra.figure_id="14b"; extra.title=titles(j); extra.caption=notes(j);
        extra.image_file="F14b.png"; extra.notes="NOAA USCRN | F14b.pdf | pairs.csv";
        extra.implementation="小时均值与小时内五分钟峰值"; extra.acceptance="小时末对齐，每小时 12 个完整时段";
        extra.generation_time=string(datetime('now','Format','yyyy-MM-dd HH:mm:ss'));
        writetable(extra,fullfile(dest,'observed_manifest.csv'),'Encoding','UTF-8');
    end
    clear closeFig
end
writetable(reg,fullfile(dest,'figure_manifest.csv'),'Encoding','UTF-8');
end

function ax=baseAxes(f,pos,ink)
ax=axes(f,'Position',pos,'Box','off','TickDir','out','XColor',ink,'YColor',ink,...
    'YGrid','on','GridAlpha',.14,'FontSize',10.5);
hold(ax,'on');
end
function label(ax,x,y,s,n,col,weight)
text(ax,x,y,s,'FontSize',n,'Color',col,'FontWeight',weight,'VerticalAlignment','middle');
end

