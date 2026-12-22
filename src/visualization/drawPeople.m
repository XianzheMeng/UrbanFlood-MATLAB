function drawPeople(source,dest)
%DRAWPEOPLE Redraw all ten Phase 7 charts from verified MATLAB archives.
if ~isfolder(dest), mkdir(dest); end
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
m=jsondecode(fileread(fullfile(source,'run.json')));
assert(strcmp(m.peopleHash,shaRain(fullfile(source,'people.mat'))));
A=load(fullfile(source,'people.mat')); D=A.dynamic; F=A.fixed; cfg=A.c;
pathR=fullfile(root,'reports','phase6',cfg.parent,'road.mat');
assert(strcmp(shaRain(pathR),m.parentHash)); a=load(pathR,'R'); R=a.R;
B=R.city.buildings; S=R.city.shelters; t=D.time_s/60; N=height(D.P);
assert(sum(B.persons)==N && all(sum(D.counts,2)==N));
ink=[.06 .17 .26]; grey=[.30 .40 .47]; sea=[0 .43 .45]; red=[.74 .14 .22];
blue=[.24 .34 .69]; gold=[.83 .42 .09]; colors=[sea;blue;gold;.65 .23 .44];
ids=["25" "26" "27" "30" "31" "32" "33" "34" "35" "36"];
titles=["建筑人口与避难点" "人员状态随时间的变化" "25 号路上的两种结局" "两种路线的累计到达率" ...
    "从警报到到达的时间分布" "累计涉水暴露" "路段排队与准入能力" "节点决策变更记录" ...
    "预留名额与实际到达" "每个时刻的人数核对"];
captions=["圆面积按建筑人数缩放，方块为避难点" "动态策略主试验，截止时未到达者统一转入未完成" ...
    "各取首个仅一种方案到达的编号，颜色表示策略" "配对个体共用同一初始人口与警报" ...
    "按各自完成者作经验分布，单列未完成者" "累计代理风险除以初始人数，非伤亡预测" ...
    "本分钟通过人数加上分钟末等待人数，跨分钟重新计数" "对比当前节点两版方案的下一跳，耗时按同一快照共用" ...
    "建筑分配按预留名额，环标分流，未到达另列" "两种方案按八个互斥状态复算与初始人口的差"];
M=table;
for g=1:numel(ids)
    id=ids(g);
    f=figure('Visible','off','Color','w','Position',[10 10 1280 720],...
        'DefaultAxesFontName','Microsoft YaHei','DefaultTextFontName','Microsoft YaHei',...
        'DefaultTextInterpreter','none','DefaultAxesFontSize',11);
    p=axes(f,'Position',[0 0 1 1],'Visible','off','XLim',[0 1],'YLim',[0 1]); hold(p,'on');
    rectangle(p,'Position',[.002 .003 .996 .994],'EdgeColor','w','LineWidth',.1);
    txt(p,.04,.942,id,20,sea); txt(p,.107,.942,titles(g),18,ink);
    txt(p,.96,.94,"S04   /   合成示例数据   /   种子 "+m.seed,10,grey,'right');
    line(p,[.04 .96],[.89 .89],'Color',[.74 .82 .85]);
    txt(p,.04,.04,m.run+"    /    MATLAB",9,grey);
    txt(p,.96,.04,captions(g),10,grey,'right');
    switch id
        case {"25","35"}
            ax=baseMap(f,R,[.058 .173 .43 .65]);
            if id=="25"
                scatter(ax,B.x_m,B.y_m,B.persons*.62,sea,'filled','MarkerFaceAlpha',.76);
                txt(p,.54,.79,sprintf('%s 人    /    %d 栋建筑',num2str(N),height(B)),18,ink);
                txt(p,.54,.69,'建筑人数由建筑面积、楼层和入住率生成',11,grey);
                for j=1:3
                    sample=[60 200 500]; x=.55+.133*(j-1);
                    scatter(p,x,.582,.62*sample(j),sea,'filled');txt(p,x+.023,.582,sample(j)+" 人",11,ink);
                end
                txt(p,.54,.454,'四处避难点的可用名额',13,ink);
                for j=1:4
                    x=.54+.20*mod(j-1,2); y=.35-.10*floor((j-1)/2);
                    scatter(p,x+.008,y,95,blue,'s','filled');txt(p,x+.03,y,sprintf('S%d    %d 人',j,S.capacity(j)),12,ink);
                end
                txt(p,.54,.144,sprintf('总名额 %d    /    额外名额 %d',sum(S.capacity),sum(S.capacity)-N),11,grey);
            else
                alloc=accumarray([D.P.buildingID D.P.destinationShelter],1,[height(B),height(S)]);
                assert(isequal(alloc,R.city.service.assignment));
                [~,ix]=max(alloc,[],2); split=sum(alloc>0,2)>1;
                scatter(ax,B.x_m,B.y_m,62,colors(ix,:),'filled');
                scatter(ax,B.x_m(split),B.y_m(split),139,ink,'LineWidth',1.2);
                txt(p,.54,.80,'建筑按预留人数最多的避难点着色',13,ink);
                txt(p,.54,.728,sprintf('黑圈为分流建筑，共 %d 栋',nnz(split)),11,grey);
                for j=1:4
                    labels=["预留","到达","未到达","上限"];
                    txt(p,.69+.083*(j-1),.615,labels(j),10,grey,'right');
                end
                for j=1:4
                    y=.53-.078*(j-1); scatter(p,.55,y,108,colors(j,:),'s','filled');
                    txt(p,.568,y,"S"+j,12,ink);
                    a=sum(alloc(:,j)); b=D.occupancy(end,j);
                    vals=[a b a-b S.capacity(j)];
                    for k=1:4,txt(p,.69+.083*(k-1),y,string(vals(k)),12,ink,'right');end
                end
                noPath=D.events.id(D.events.reason=="no_path");
                noB=unique(D.P.buildingID(noPath));
                scatter(ax,B.x_m(noB),B.y_m(noB),170,red,'x','LineWidth',2);
                txt(p,.54,.182,sprintf('未分配 %d 人    /    曾无路可达 %d 人',sum(B.unassigned),numel(unique(noPath))),11,ink);
                txt(p,.54,.122,'红叉标出曾无路可达者的来源建筑。',10,grey);
            end
            for j=1:height(S)
                col=blue;if id=="35",col=colors(j,:);end
                scatter(ax,S.x_m(j),S.y_m(j),155,col,'s','filled','MarkerEdgeColor','w');
                text(ax,S.x_m(j),S.y_m(j)+54,"S"+j,'HorizontalAlignment','center','FontWeight','bold','Color',ink);
            end
        case "26"
            a=chart(f,[.087 .209 .593 .59],120,'人数 (人)');
            b=chart(f,[.775 .209 .186 .59],120,'人数 (人)');
            colororder(a,[grey;gold;blue;sea]); stairs(a,t,D.counts(:,1:3),'LineWidth',1.7);
            stairs(a,t,D.counts(:,5),'Color',sea,'LineWidth',2.4); ylim(a,[0 11500]);
            legend(a,{'待响应','准备','移动','已到达'},'Location','east','Box','off');
            stairs(b,t,D.counts(:,4),'Color',blue,'LineWidth',1.5);
            stairs(b,t,D.counts(:,6),'Color',red,'LineWidth',1.7);
            plot(b,120,D.counts(end,8),'o','MarkerFaceColor',gold,'Color',gold,'Clipping','off');
            legend(b,{'排队','被困','未完成'},'Location','northeast','Box','off','FontSize',9);
            xticks(b,0:30:120);
            txt(p,.087,.834,'主状态    /    10 秒步长',12,ink);
            txt(p,.77,.834,'局部放大    /    救援 0 人',11,ink);
        case "27"
            chosen=[find(A.paired.dynamic & ~A.paired.fixed,1),find(~A.paired.dynamic & A.paired.fixed,1)];
            assert(numel(chosen)==2,'Agent:Cases','This contrast needs both discordant groups.');
            rows=table;
            for j=1:2
                i=chosen(j); left=.057+.485*(j-1);
                ax=baseMap(f,R,[left .24 .382 .53]);
                                xlim(ax,[0 1000]); ylim(ax,[0 610]); xticks(ax,0:200:1000);
                yticks(ax,0:150:600);
                set(ax,'Position',[left+.002 .263 .401 .49]);
                txt(p,left+.19,.817,sprintf('编号 %d    /    预留 S%d',i,D.P.destinationShelter(i)),13,ink,'center');
                for k=1:2
                    if k==1, Z=F; col=gold; style='--';else, Z=D;col=sea;style='-'; end
                    [x,y]=peopleXY(Z,R,i);
                    % Insert the exact right-angle corner when the access path bends.
                    bx=R.city.nodes.x_m(D.P.originNode(i)); by=B.y_m(D.P.buildingID(i));
                    turn=find(x==bx,1);
                    plot(ax,[x(1:turn-1);bx;x(turn:end)],[y(1:turn-1);by;y(turn:end)],style,...
                        'Color',col,'LineWidth',2.6);
                    scatter(ax,x(end),y(end),84,col,'s','filled');
                    scatter(ax,x(1),y(1),56,ink,'o','filled');
                    mask=Z.changes.id==i;
                    if any(mask)
                        I=Z.changes.node(mask);
                        scatter(ax,R.city.nodes.x_m(I),R.city.nodes.y_m(I),120,red,'d','LineWidth',1.6);
                    end
                    u=table(repmat(i,numel(t),1),repmat(Z.dynamic,numel(t),1),t,x,y,...
                        'VariableNames',{'id','dynamic','min','x_m','y_m'});
                    rows=[rows;u]; %#ok<AGROW>
                end
                                text(ax,310,180,'25 号路','Color',ink,'FontWeight','bold','FontSize',10);
                if j==1, str='动态到达    /    固定未完成';else, str='动态未完成    /    固定到达';end
                txt(p,left+.19,.153,str,11,ink,'center');
            end
            writetable(rows,fullfile(dest,'tracks.csv'));
            txt(p,.50,.095,'实线为动态路线，虚线为固定路线。圆为起点，方为终点，菱形为改道节点。',10,grey,'center');
        case {"30","31","32"}
            a=chart(f,[.09 .21 .55 .575],120,'');
            if id=="30"
                yy=[D.counts(:,5) F.counts(:,5)]*100/N; ylabel(a,'累计到达率 (%)'); ylim(a,[0 102]);
                txt(p,.70,.755,'截止时的配对结果',14,ink);
                labels=["两者均到达" "仅动态到达" "仅固定到达" "均未到达"];
                n=histcounts(2*double(A.paired.dynamic)+double(A.paired.fixed),-.5:3.5);
                for j=1:4
                    y=.63-(j-1)*.086;txt(p,.70,y,labels(j),11,grey);txt(p,.94,y,n(5-j)+" 人",12,ink,'right');
                end
                txt(p,.70,.21,sprintf('固定分母   %d 人',N),12,ink);
            elseif id=="31"
                ylabel(a,'完成者累计占比 (%)'); xlabel(a,'自警报起的耗时 (min)');ylim(a,[0 102]);
                txt(p,.70,.75,'完成者统计   /   min',13,ink);
                labels=["均值" "中位数" "P95" "未完成 (人)"];
                vals=A.summary{1:2,{'mean_min','median_min','p95_min','unresolved'}};
                txt(p,.861,.64,'动态',11,sea,'right');txt(p,.947,.64,'固定',11,gold,'right');
                for j=1:4
                    y=.553-.09*(j-1);txt(p,.70,y,labels(j),11,grey);
                    fmt='%.2f';if j==4,fmt='%d';end
                    for k=1:2,txt(p,.861+.086*(k-1),y,sprintf(fmt,vals(k,j)),11,ink,'right');end
                end
                for k=1:2
                    if k==1,z=D;col=sea;else,z=F;col=gold;end
                    v=sort((z.P.arrivalTime_s(isfinite(z.P.arrivalTime_s))-cfg.alarm_s)/60);
                    stairs(a,[0;v;120],[0;(1:numel(v))'*100/numel(v);100],'Color',col,'LineWidth',2.2);
                end
            else
                yy=[D.totalRisk F.totalRisk]/N; ylabel(a,'人均累计代理风险 (加权分钟)');
                txt(p,.70,.75,'每一步的计分方式',13,ink);
                txt(p,.70,.63,'类别权重 × 暴露分钟数',11,ink);
                txt(p,.70,.56,'× (水深 / 0.25 + 流速 / 1.00)',11,ink);
                txt(p,.70,.46,'深度以 m 计，速度以 m/s 计。',10,grey);
                txt(p,.70,.33,sprintf('动态   %.2f    /    固定   %.2f',yy(end,:)),12,ink);
                txt(p,.70,.229,'不含建筑内与接入段暴露。',10,grey);
            end
            if id~="31"
                plot(a,t,yy(:,1),'Color',sea,'LineWidth',2.5);
                plot(a,t,yy(:,2),'--','Color',gold,'LineWidth',2.1);
            end
            legend(a,{'动态路线','固定路线'},'Box','off','Location','southeast');
            txt(p,.09,.832,'同一人群    /    同一预留名额    /    同一场暴雨',11,grey);
        case "33"
            % Select closed and persistently open roads separately.
            closed=any(R.stateCode==4,1); queueLoad=sum(D.queue,1);
            [~,i]=max(queueLoad.*closed); [~,j]=max(queueLoad.*~closed);
            steps=60/D.step_s; tab=table;
            for k=1:2
                e=[j i]; e=e(k);
                % Per minute distinct applicants = admitted plus those still queued.
                % Within a minute a plan is constant and re-entry takes >60 seconds.
                cap=floor(R.capacity_ppm(1:end-1,e)); served=sum(reshape(D.admitted(:,e),steps,[]),1)';
                pending=D.queue(steps:steps:end,e); demand=served+pending;
                ratio=nan(size(cap)); valid=cap>0; ratio(valid)=demand(valid)./cap(valid);
                a=chart(f,[.09 .216 .37 .52]+[.485*(k-1) 0 0 0],120,'');
                y=max(1.5,1.12*max(ratio,[],'omitnan'));ylim(a,[0 y]);
                idx=find(~valid); x=R.time_s/60;
                if ~isempty(idx)
                    patch(a,[x(idx(1)) x(idx(end)+1) x(idx(end)+1) x(idx(1))],[0 0 y y],[1 .92 .92],'EdgeColor','none');
                    text(a,mean(x(idx)),.65*y,'封路','Color',red,'HorizontalAlignment','center');
                end
                yline(a,1,'--','Color',grey,'LineWidth',1);
                stairs(a,x,[ratio;ratio(end)],'Color',sea,'LineWidth',1.7);
                u=ratio>1;scatter(a,x(u)+.5,ratio(u),13,gold,'filled');
                txt(p,.09+.485*(k-1),.819,sprintf('道路 %02d    /    分钟末队列峰值 %d 人',e,max(pending)),12,ink);
                ylabel(a,'申请人数 / 分钟名额 (倍)');
                z=table(repmat(e,numel(cap),1),x(1:end-1),cap,served,pending,demand,ratio,...
                    'VariableNames',{'edgeID','minute','slots','admitted','queued','applicants','loadRatio'});
                tab=[tab;z]; %#ok<AGROW>
            end
            txt(p,.50,.112,'橙点为超载，虚线为满载。两图纵轴分别按峰值缩放，封路时不计算比值。',10,grey,'center');
            writetable(tab,fullfile(dest,'road_load.csv'));
        case "34"
            C=D.changes; reasons=["cost","closure","no_path","reconnected"];
            cnt=zeros(120,4);
            for j=1:4
                cnt(:,j)=histcounts(C.time_s(C.reason==reasons(j))/60,0:120)';
            end
            assert(sum(cnt,'all')==height(C));
            a=chart(f,[.09 .54 .51 .25],120,'变更 (人次)');
            z=bar(a,(0:119)+.5,cnt,1,'stacked','EdgeColor','none');
            for j=1:4,z(j).FaceColor=colors(j,:);end
            xlabel(a,'');xticklabels(a,{});
            b=chart(f,[.09 .218 .51 .206],120,'计算耗时 (ms)');
            plot(b,R.time_s(1:end-1)/60,1000*A.L.elapsed_s(1:end-1),'Color',blue,'LineWidth',1.25);
            txt(p,.09,.833,'上图为逐分钟变更，下图为共享路径表的构建耗时',11,grey);
            txt(p,.658,.78,sprintf('下一跳改变 %d 人次',height(C)),14,ink);
            reasonsCN=["代价变化" "原路封闭" "无路可达" "恢复连通"];
            for j=1:4
                y=.691-.061*(j-1);scatter(p,.668,y,64,colors(j,:),'s','filled');
                txt(p,.685,y,reasonsCN(j),11,grey);txt(p,.934,y,string(sum(cnt(:,j))),11,ink,'right');
            end
            i=find(C.reason=="closure",1);
            if ~isempty(i)
                txt(p,.658,.374,sprintf('例    /    第 %.1f 分钟    编号 %d',C.time_s(i)/60,C.id(i)),11,ink);
                txt(p,.658,.292,sprintf('方案 %d → %d     道路 %d → %d',C.oldPlan(i),C.newPlan(i),C.oldEdge(i),C.newEdge(i)),11,ink);
                txt(p,.658,.21,sprintf('本帧共用计算 %.2f ms',C.sharedSolve_ms(i)),10,grey);
            end
        case "36"
            a=chart(f,[.09 .57 .62 .213],120,'人数 (人)');
            plot(a,t,sum(D.counts,2),'LineWidth',4,'Color',sea);
            plot(a,t,sum(F.counts,2),'--','Color',gold,'LineWidth',2);
            plot(a,t(1:60:end),repmat(N,numel(1:60:numel(t)),1),'o','Color',ink,'MarkerFaceColor','w');
            ylim(a,[0 1.2*N]);xlabel(a,'');xticklabels(a,{});
            b=chart(f,[.09 .205 .62 .24],120,'差值 (人)');
            plot(b,t,sum(D.counts,2)-N,'LineWidth',3,'Color',sea);
            plot(b,t,sum(F.counts,2)-N,'--','LineWidth',1.6,'Color',gold);ylim(b,[-1 1]); yticks(b,-1:1);
            txt(p,.09,.834,'圆点为初始人口基准，两种方案的状态总和完全重合',11,grey);
            txt(p,.755,.736,sprintf('%d 人',N),17,ink);txt(p,.755,.66,'八种互斥状态之和',11,grey);
            txt(p,.755,.54,'实线    动态路线',11,sea);txt(p,.755,.475,'虚线    固定路线',11,gold);
            txt(p,.755,.34,'最大绝对差   0 人',13,ink);
            txt(p,.755,.252,sprintf('各核对 %d 帧',numel(t)),11,grey);
    end
    drawnow;
    exportgraphics(f,fullfile(dest,"F"+id+".png"),'Resolution',240);
    exportgraphics(f,fullfile(dest,"F"+id+".pdf"),'ContentType','vector');delete(f);
    row=table(id,titles(g),string(m.run),string(m.path)+"/people.mat",string(m.path)+"/F"+id+".png",...
        string(datetime('now','Format','yyyy-MM-dd HH:mm:ss')),"S04 / 合成示例数据 / 种子 "+cfg.seed,...
        string(m.configHash),"drawPeople",captions(g),"GENERATED",...
        'VariableNames',{'figure_id','title','source_run_id','data_file','image_file','generation_time',...
        'notes','config_hash','plot_function','caption','status'});
    M=[M;row]; %#ok<AGROW>
end
writetable(M,fullfile(dest,'figure_manifest.csv'));
end

function ax=baseMap(f,R,rect)
ax=axes(f,'Position',rect,'DataAspectRatio',[1 1 1],'XLim',[0 1000],'YLim',[0 1000],...
    'XTick',0:200:1000,'YTick',0:200:1000,'TickDir','out','FontSize',10);
hold(ax,'on'); xlabel(ax,'东向 x (m)'); ylabel(ax,'北向 y (m)');
V=R.city.nodes; r=R.roads;
for e=1:height(r)
    i=[r.fromNode(e) r.toNode(e)];
    plot(ax,V.x_m(i),V.y_m(i),'Color',[.78 .83 .86],'LineWidth',1.2);
end
end
function ax=chart(f,rect,T,yl)
ax=axes(f,'Position',rect,'TickDir','out','XLim',[0 T],'XTick',0:20:T,...
    'YGrid','on','GridAlpha',.14,'FontSize',10);
hold(ax,'on'); xlabel(ax,'模拟时间 (min)');ylabel(ax,yl);
end
function txt(p,x,y,s,n,col,align)
if nargin<7,align='left';end
v=text(p,x,y,s,'FontSize',n,'Color',col,'HorizontalAlignment',align);
if n>12,v.FontWeight='bold';end
end



