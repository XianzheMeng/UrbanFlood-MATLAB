function replaySurface(source,dest)
%REPLAYSURFACE Make an offline time-lapse from real stored states (4 min/frame).
% Uses hidden MATLAB graphics. No interpolated frames or synthetic transitions.
data=fullfile(source,'surface.mat');
meta=jsondecode(fileread(fullfile(source,'run.json')));
assert(strcmp(shaRain(data),meta.dataHash),'Runoff:Hash','Source hash mismatch.');
D=load(data); s=D.focus; t=D.city.terrain;
file=fullfile(dest,'S04_replay.gif');
assert(~isfile(file),'Runoff:Exists','Use a fresh replay folder.');
if ~isfolder(dest), mkdir(dest); end
f=figure('Visible','off','Position',[10 10 940 592],'Color','white',...
    'DefaultAxesFontName','Microsoft YaHei','DefaultTextFontName','Microsoft YaHei',...
    'DefaultTextInterpreter','none','DefaultAxesFontSize',10);
closer=onCleanup(@()delete(f));
ink=[.06 .17 .26]; teal=[.00 .45 .45]; orange=[.81 .31 .11];
p=axes(f,'Position',[0 0 1 1],'Visible','off','XLim',[0 1],'YLim',[0 1]); hold(p,'on');
line(p,[0 0 1 1],[0 1 1 0],'Color','white');
text(p,.04,.94,'09b    地表积水演化','Color',ink,'FontSize',17,'FontWeight','bold');
text(p,.96,.94,'S04    /    合成示例数据    /    种子 24104','HorizontalAlignment','right','Color',teal,'FontSize',10);
line(p,[.04 .96],[.89 .89],'Color',[.72 .79 .82]);
text(p,.04,.044,[meta.run '    /    surface.mat    /    每帧 4 min'],'Color',ink,'FontSize',9);
text(p,.96,.044,'灰块为建筑    /    未启用管网','HorizontalAlignment','right','Color',ink,'FontSize',9);
pos=[.077 .242 .38 .604]; ax=axes(f,'Position',pos,'Color',[.78 .8 .82]); hold(ax,'on');
im=imagesc(ax,t.xCenters,t.yCenters,zeros(size(t.Z)));
im.CDataMapping='direct';
pal=[.97 .985 .99;.78 .92 .91;.32 .73 .76;.04 .48 .62;.09 .27 .48;.17 .10 .33];
colormap(ax,[interp1(linspace(0,1,6),pal,linspace(0,1,255));.78 .80 .82]);
lim=ceil(20*max(s.peak,[],'all'))/20;
clim(ax,[0 sqrt(lim)]); set(ax,'YDir','normal','DataAspectRatio',[1 1 1],...
    'XLim',[0 1000],'YLim',[0 1000],'XTick',0:250:1000,'YTick',0:250:1000,'Layer','top','Box','on');
xlabel(ax,'东向 x (m)'); ylabel(ax,'北向 y (m)');
% A separate axis prevents the building index from entering the depth scale.
bar=axes(f,'Position',[.078 .118 .378 .02]);
imagesc(bar,1:255,[0 1],repmat(1:255,2,1));
colormap(bar,interp1(linspace(0,1,6),pal,linspace(0,1,255)));
ticks=[0 .01 .05 .1 .2 .35 lim];
set(bar,'YTick',[],'XTick',1+254*sqrt(ticks/lim),'XTickLabel',compose('%.2f',ticks),...
    'FontSize',9,'TickDir','out','TickLength',[.012 0],'Layer','top','Box','on');
text(p,.56,.827,'时间 (min)         最大水深 (m)      面积 (ha)','Color',ink,'FontSize',11);
h1=text(p,.56,.737,'','Color',teal,'FontSize',18,'FontWeight','bold');
h2=text(p,.718,.737,'','Color',teal,'FontSize',18,'FontWeight','bold');
h3=text(p,.878,.737,'','Color',teal,'FontSize',18,'FontWeight','bold');
text(p,.56,.619,'水深超过 5 cm 的地面面积','Color',ink,'FontSize',12);
text(p,.56,.134,'左图色标为水深 (m)，采用平方根色阶。','Color',ink,'FontSize',10);
bx=axes(f,'Position',[.59 .269 .352 .296]); hold(bx,'on');
L=s.ledger;
plot(bx,L.time_s/60,L.area_m2/1e4,'Color',[.75 .81 .85],'LineWidth',1.4);
lineHandle=plot(bx,NaN,NaN,'Color',teal,'LineWidth',2);
dot=scatter(bx,0,0,45,orange,'filled');
set(bx,'XLim',[0 120],'YLim',[0 10],'XTick',0:30:120,'YGrid','on','TickDir','out');
xlabel(bx,'时间 (min)'); ylabel(bx,'面积 (ha)');
% Fixed perceptual palette shared by all frames. 15-bit lookup in base MATLAB.
grey=linspace(0,1,32)';
cmap=[interp1(linspace(0,1,6),pal,linspace(0,1,128));grey grey grey;...
    .78 .80 .82; .75 .81 .85; .72 .79 .82; ink;teal;orange;...
    linspace(0,1,30)'*(1-ink)+ink;linspace(0,1,30)'*(1-teal)+teal;...
    linspace(0,1,30)'*(1-orange)+orange];
k=(0:32767)'; rgbKey=[floor(k/1024) mod(floor(k/32),32) mod(k,32)]/31;
dist=Inf(size(k)); lookup=zeros(size(k),'uint8');
for i=1:size(cmap,1)
    err=sum((rgbKey-cmap(i,:)).^2,2);
    take=err<dist; lookup(take)=uint8(i-1); dist(take)=err(take);
end
for j=1:4:numel(s.frameTimes)
    when=s.frameTimes(j); i=find(L.time_s==when,1);
    values=1+round(254*sqrt(s.frames(:,:,j)/lim)); values(t.buildingMask)=256;
    im.CData=values;
    h1.String=sprintf('%03d',when/60); h2.String=sprintf('%.3f',L.max_m(i));
    h3.String=sprintf('%.2f',L.area_m2(i)/1e4);
    lineHandle.XData=L.time_s(1:i)/60; lineHandle.YData=L.area_m2(1:i)/1e4;
    dot.XData=when/60; dot.YData=L.area_m2(i)/1e4;
    drawnow;
    rgb=print(f,'-RGBImage','-r96');
    key=floor(double(rgb)/8);
    idx=lookup(1+key(:,:,1)*1024+key(:,:,2)*32+key(:,:,3));
    idx(all(rgb==255,3))=159;
    if j==1
        imwrite(idx,cmap,file,'gif','LoopCount',Inf,'DelayTime',.65);
    else
        imwrite(idx,cmap,file,'gif','WriteMode','append','DelayTime',.24+.8*(j==numel(s.frameTimes)));
    end
end
assert(numel(imfinfo(file))==numel(1:4:numel(s.frameTimes)));
end

