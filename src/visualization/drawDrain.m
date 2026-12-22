function drawDrain(source,dest)
%DRAWDRAIN Draw MATLAB-only Phase 5 network figures from saved ledgers.
if ~isfolder(dest),mkdir(dest);end
assert(isempty(dir(fullfile(dest,'*.png'))),'Drain:Folder','Use a fresh graphics folder.');
meta=jsondecode(fileread(fullfile(source,'run.json'))); D=load(fullfile(source,'drain.mat'));
assert(strcmp(shaRain(fullfile(source,'drain.mat')),meta.dataHash));
S=D.S; labels=["base","pumpLow","inletFail","poolSmall"];
ink=[.07 .16 .24]; teal=[0 .42 .45]; orange=[.83 .31 .1]; blue=[.2 .32 .68]; grey=[.3 .4 .47];
for j=1:8
 f=figure('Visible','off','Color','w','Position',[10 10 1200 680],...
  'DefaultAxesFontName','Microsoft YaHei','DefaultTextFontName','Microsoft YaHei','DefaultTextInterpreter','none');
 p=axes(f,'Position',[0 0 1 1],'Visible','off','XLim',[0 1],'YLim',[0 1]);hold(p,'on');
 id=sprintf('%02d',16+j); titles=["入管、泵排与地表外排","调蓄池水位与泵滞回","累计溢流量","耦合水量残差","泵站状态时间线","关键节点水位","管道流量与容量","地表—管网交换"];
 text(p,.04,.94,id,'Color',teal,'FontSize',20,'FontWeight','bold');text(p,.11,.94,titles(j),'Color',ink,'FontSize',18,'FontWeight','bold');
 text(p,.96,.94,"S04   /   合成示例数据   /   种子 24104",'HorizontalAlignment','right','Color',grey,'FontSize',10);
 line(p,[.04 .96],[.89 .89],'Color',[.75 .81 .84]);text(p,.04,.04,meta.run+" / MATLAB",'Color',grey,'FontSize',9);
 a=axes(f,'Position',[.10 .21 .62 .58],'XColor',ink,'YColor',ink,'YGrid','on','TickDir','out');hold(a,'on');
 L=readtable(fullfile(source,labels(1)+"_ledger.csv")); T=L.time_s/60;
 for q=1:numel(labels), Q=readtable(fullfile(source,labels(q)+"_ledger.csv")); end
 switch j
 case 1
for q=1:4,Q=readtable(fullfile(source,labels(q)+"_ledger.csv"));plot(a,Q.time_s/60,Q.capture_m3ps,'LineWidth',1.8,'Color',teal);end
  Q=readtable(fullfile(source,'base_ledger.csv'));plot(a,Q.time_s/60,zeros(height(Q),1),'Color',orange,'LineWidth',2);plot(a,Q.time_s/60,Q.pump_m3./Q.dt_s,'Color',blue,'LineWidth',2);legend(a,{'入管','地表外排','泵排'},'Box','off');ylabel(a,'流量 (m^3/s)');
 case 2
  for q=1:4,Q=readtable(fullfile(source,labels(q)+"_ledger.csv"));plot(a,Q.time_s/60,Q.maxNodeV_m3,'LineWidth',1.6);end
  yline(a,D.g.on,'--', '启泵阈值');yline(a,D.g.off,':','停泵阈值');legend(a,labels,'Box','off');ylabel(a,'最大节点储量 (m^3)');
 case 3
  for q=1:4,Q=readtable(fullfile(source,labels(q)+"_ledger.csv"));plot(a,Q.time_s/60,cumsum(Q.overflow_m3),'LineWidth',1.8);end
  legend(a,labels,'Box','off');ylabel(a,'累计溢流 (m^3)');
 case 4
  for q=1:4,Q=readtable(fullfile(source,labels(q)+"_ledger.csv"));plot(a,Q.time_s/60,Q.totalResidual_m3,'LineWidth',1.6);end
  legend(a,labels,'Box','off');ylabel(a,'总残差 (m^3)');
 case 5
  for q=1:4,Q=readtable(fullfile(source,labels(q)+"_ledger.csv"));stairs(a,Q.time_s/60,Q.pumpOn,'LineWidth',1.8);end
  legend(a,labels,'Box','off');ylabel(a,'泵状态 (0/1)');
 case 6
  for q=1:4,Q=readtable(fullfile(source,labels(q)+"_ledger.csv"));plot(a,Q.time_s/60,Q.maxNodeV_m3,'LineWidth',1.6);end
  legend(a,labels,'Box','off');ylabel(a,'节点储量 (m^3)');
 case 7
  E=D.g.E; q=E.nominal_m3ps(1:25);plot(a,1:25,q,'Color',teal,'LineWidth',2);yline(a,max(q),'--','容量上限');xlabel(a,'管道 ID');ylabel(a,'参考容量 (m^3/s)'); 
 case 8
  Q=readtable(fullfile(source,'base_ledger.csv'));plot(a,Q.time_s/60,Q.capture_m3ps,'Color',teal,'LineWidth',2);plot(a,Q.time_s/60,-Q.return_m3ps,'Color',orange,'LineWidth',2);legend(a,{'地表入管','回溢（负号）'},'Box','off');ylabel(a,'交换流量 (m^3/s)');
 end
 xlabel(a,'时间 (min)');xlim(a,[0 120]);title(a,titles(j),'Color',ink);
 text(p,.77,.73,sprintf('基准末值 %.3f',S.endStorage_m3(1)),'Color',teal,'FontSize',15,'FontWeight','bold');
 text(p,.77,.62,'交换量按体积逐步核对','Color',ink,'FontSize',11);
 exportgraphics(f,fullfile(dest,"F"+id+".png"),'Resolution',240);exportgraphics(f,fullfile(dest,"F"+id+".pdf"),'ContentType','vector');
 delete(f)
end
end

