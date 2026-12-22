function drawRoute(source,dest)
%DRAWROUTE Render figures 28--35 from the Phase 8 evidence files.
if ~isfolder(dest),mkdir(dest);end
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
m=jsondecode(fileread(fullfile(source,'run.json')));
assert(strcmp(m.routeHash,shaRain(fullfile(source,'route.mat'))) && strcmp(m.compareHash,shaRain(fullfile(source,'compare.mat'))));
A=load(fullfile(source,'route.mat')); Z=A.Z; L=A.L;
b=load(fullfile(source,'compare.mat')); T=b.T;
file=fullfile(root,'reports','phase6',A.c.parent,'road.mat');
assert(strcmp(shaRain(file),A.c.parentHash));r=load(file,'R');R=r.R;
B=R.city.buildings;S=R.city.shelters;t=Z.time_s/60;N=height(Z.P);
ink=[.06 .17 .26]; grey=[.30 .40 .47]; sea=[0 .43 .45]; red=[.74 .14 .22];
blue=[.24 .34 .69]; gold=[.80 .38 .06]; colors=[sea;blue;gold;.65 .23 .44];
tags=["fixed" "risk" "window" "progressive" "flow"]; labels=["固定" "原动态" "时间窗" "逐分钟" "逐分钟＋流"];
pal=[gold;grey;sea;blue;.65 .23 .44]; style=["-" ":" "-" "--" "-."];
titles=["同一时刻，绕远能否更快？" "四处避难点的接收进度" "截止时还有多少人未到达？" ...
    "从警报到到达的时间分布" "行走、排队与停留的累计暴露" "关键道路的需求与准入能力" ...
    "节点决策变更时间线" "最小费用流的服务范围"];
captions=["时间与风险按当前快照折算，未计后续路况变化" "逐分钟策略，原预留方案。最近点请求单独核算" ...
    "初始人口固定，未增加新需求。折线每 10 秒更新" "各组只统计完成者，未完成者另列" ...
    "全体人员的风险代理均值，不能解释为伤亡概率" "逐分钟策略。跨分钟排队重复计入需求，零容量留空" ...
    "同一帧共用一次求解，次数按个人下一跳的变化统计" "仅在出发前分配。圆点按主目的地着色，黑环表示分流"];
M=table;
for g=1:8
    id=string(27+g);status="GENERATED";
    f=figure('Visible','off','Color','w','Position',[10 10 1280 720],...
        'DefaultAxesFontName','Microsoft YaHei','DefaultTextFontName','Microsoft YaHei',...
        'DefaultTextInterpreter','none','DefaultAxesFontSize',11);
    p=axes(f,'Position',[0 0 1 1],'Visible','off','XLim',[0 1],'YLim',[0 1]);hold(p,'on');
    rectangle(p,'Position',[.002 .003 .996 .994],'EdgeColor','w','LineWidth',.1);
    txt(p,.04,.942,id,20,sea);txt(p,.107,.942,titles(g),18,ink);
    txt(p,.96,.94,"S04   /   合成示例数据   /   种子 "+m.seed,10,grey,'right');
    line(p,[.04 .96],[.89 .89],'Color',[.74 .82 .85]);
    txt(p,.04,.04,m.run+"    /    MATLAB",9,grey); txt(p,.96,.04,captions(g),10,grey,'right');
    switch id
        case "28"
            E=b.examples; status="PARTIAL / MPC NOT IMPLEMENTED";
            txt(p,.08,.808,sprintf('第 %g 分钟     /     节点 %d 至 %d     /     人员 %d',E.time_s(1)/60,E.source(1),E.sink(1),E.id(1)),13,ink);
            a=baseMap(f,R,[.078 .235 .435 .492]);ylim(a,[0 550]);yticks(a,0:100:500);
            for j=1:2
                nodes=sscanf(erase(E.nodes(j),["[","]"]),'%d');
                sty=["-","--"]; col=[gold;sea];
                plot(a,L.xy(nodes,1),L.xy(nodes,2),sty(j),'Color',col(j,:),'LineWidth',5-j);
            end
            q=[E.source(1);E.sink(1)];
            scatter(a,L.xy(q,1),L.xy(q,2),80,ink,'filled');
            text(a,L.xy(q,1),L.xy(q,2)+38,["起点";"S3"],'HorizontalAlignment','center','Color',ink);
            txt(p,.55,.795,'路线',11,grey);
            for j=1:3
                s=["距离 (m)" "行走 (min)" "风险 (s)"];txt(p,.65+.097*j,.795,s(j),11,grey,'right');
            end
            labs=["实线   最短" "虚线   动态安全" "同线   时间窗"];col=[gold;sea;sea];
            for j=1:3
                y=.795-.086*j; v=[E.length_m(j),E.travel_s(j)/60,E.risk_s(j)];
                txt(p,.55,y,labs(j),11,col(j,:));
                for h=1:3,txt(p,.65+.097*h,y,sprintf('%.1f',v(h)),12,ink,'right');end
            end
            txt(p,.55,.432,'逐分钟预测     当前无允许路径',12,red);
            txt(p,.55,.336,'MPC                 NOT IMPLEMENTED',11,grey);
            txt(p,.55,.208,sprintf('三条可行路线另有 %.2f min 预计排队',E.queue_s(1)/60),11,grey);
        case "29"
            for j=1:4
                x=.086+.474*mod(j-1,2); y=.594-.411*floor((j-1)/2);
                a=chart(f,[x y .375 .174],120,'人数');
                plot(a,t,Z.occupancy(:,j),'LineWidth',2,'Color',colors(j,:));
                yline(a,S.capacity(j),'--','Color',ink);ylim(a,[0 S.capacity(j)*1.14]);
                if j<=2,xlabel(a,'');end
                over=max(0,sum(A.X.nominal.nearest(:,j))-S.capacity(j));
                txt(p,x,y+.055+.174,sprintf('S%d     到达 %d / %d 人      最近点超额请求 %d 人',j,Z.occupancy(end,j),S.capacity(j),over),11,ink);
            end
        case {"30","31","32"}
            g31=id=="31";g32=id=="32";
            if g31
                a=chart(f,[.085 .195 .428 .58],120,'完成者累计比例 (%)');xlabel(a,'警报后耗时 (min)');
                txt(p,.55,.801,'策略',11,grey);cols=["均值" "中位数" "P95" "未到达"];
                for j=1:4,txt(p,.644+.078*j,.801,cols(j),10,grey,'right');end
                txt(p,.55,.205,'前三列单位为分钟，末列单位为人',10,grey);
            else
                a=chart(f,[.089 .197 .553 .6],120,'累计到达率 (%)');
                hdr="未到达人数";if g32,hdr="人均加权分钟";ylabel(a,'人均累计风险 (加权分钟)');end
                txt(p,.71,.78,'策略',11,grey);txt(p,.948,.78,hdr,11,grey,'right');
            end
            for j=1:numel(tags)
                z=b.data.(tags(j));row=T(T.tag==tags(j),:);
                y=.782-.094*j;
                if g31
                    v=sort(z.arrival(isfinite(z.arrival))-A.c.alarm_s)/60;
                    stairs(a,[0;v;120],100*[0; (1:numel(v))';numel(v)]/numel(v),style(j),'Color',pal(j,:),'LineWidth',1.8);
                    txt(p,.55,y,labels(j),10,pal(j,:));u=[row.mean_min row.median_min row.p95_min];
                    for h=1:3,txt(p,.644+.078*h,y,sprintf('%.1f',u(h)),11,ink,'right');end
                    txt(p,.956,y,string(row.unresolved),11,ink,'right');
                else
                    value=100*z.counts(:,5)/N; str=string(row.unresolved);
                    if g32,value=z.totalRisk/N;str=sprintf('%.2f',value(end));end
                    plot(a,t,value,style(j),'Color',pal(j,:),'LineWidth',2);
                    line(p,[.682 .706],[y y],'Color',pal(j,:),'LineStyle',style(j),'LineWidth',2);
                    txt(p,.717,y,labels(j),11,pal(j,:));txt(p,.948,y,str,12,ink,'right');
                end
            end
            if g32
                txt(p,.69,.206,'每分钟计入组别系数乘以',10,grey);
                txt(p,.69,.152,'水深 / 0.25 m ＋ 流速 / (1 m/s)',10,grey);
            elseif ~g31
                txt(p,.69,.183,sprintf('分母固定为 %d 人',N),12,ink);
            end
        case "33"
            closed=any(R.stateCode(1:end-1,:)==4,1); q=sum(Z.queue,1);
            [~,i]=max(q-1e9*closed);[~,j]=max(q-1e9*~closed);edges=[i j];
            for h=1:2
                e=edges(h); x=.086+.472*(h-1);
                a=chart(f,[x .215 .38 .505],120,'需求 / 容量');
                cap=floor(R.capacity_ppm(1:end-1,e));steps=60/Z.step_s;
                served=sum(reshape(Z.admitted(:,e),steps,[]),1)';
                demand=served+Z.queue(steps:steps:end,e);
                ok=cap>0;ratio=nan(size(cap));ratio(ok)=demand(ok)./cap(ok);
                assert(all(served<=cap)); lim=max(1.5,1.15*max(ratio,[],'omitnan'));ylim(a,[0 lim]);
                d=diff([0;double(~ok);0]);lo=find(d==1)-1;hi=find(d==-1)-1;
                for k=1:numel(lo)
                    patch(a,[lo(k) hi(k) hi(k) lo(k)],[0 0 lim lim],[1 .90 .90],'EdgeColor','none');
                end
                yline(a,1,'--','Color',grey);
                stairs(a,(0:120)',[ratio;ratio(end)],'Color',sea,'LineWidth',1.7);
                txt(p,x,.804,sprintf('道路 %d      超过容量 %d 分钟     关闭 %d 分钟',e,nnz(ratio>1),nnz(~ok)),11,ink);
            end
            txt(p,.51,.102,'需求取当分钟准入人数与分钟末排队人数之和，虚线表示满负荷，浅红色表示关闭',10,grey,'center');
        case "34"
            C=routeEvents(R,Z,L);
            assert(issorted(C.time_s) && height(C)==T.changes(T.tag=="progressive"));
            labs=["cost","queue_or_cost","forecast","no_admissible_path","reconnected","disconnected"];
            cn=["代价变化","队列或代价","预测改道","预测无路","路径恢复","实际断连"];
            col=[sea;blue;gold;.68 .29 .5;.39 .54 .12;red];counts=zeros(120,numel(labs));
            for j=1:numel(labs)
                counts(:,j)=accumarray(1+floor(C.time_s(C.reason==labs(j))/60),1,[120,1]);
                y=.776-.060*j; scatter(p,.697,y,55,col(j,:),'s','filled');
                txt(p,.714,y,cn(j),11,grey);txt(p,.94,y,string(sum(counts(:,j))),11,ink,'right');
            end
            assert(sum(counts,'all')==height(C));
            a=chart(f,[.089 .207 .548 .544],120,'每分钟变更次数');h=bar(a,(.5:119.5)',counts,1,'stacked','EdgeColor','none');
            for j=1:numel(h),h(j).FaceColor=col(j,:);end
            txt(p,.09,.822,sprintf('逐分钟预测    /    %d 次变更    /    涉及 %d 人',height(C),numel(unique(C.id))),12,ink);
            i=find(C.id==A.o.testCaseID & C.newEdge==0,1);
            if ~isempty(i)
                txt(p,.69,.32,sprintf('%d 号    第 %g 分钟',C.id(i),C.time_s(i)/60),12,ink);
                txt(p,.69,.252,sprintf('方案 %d → %d    道路 %d → 等待',C.oldPlan(i),C.newPlan(i),C.oldEdge(i)),11,ink);
                txt(p,.69,.184,sprintf('当帧求解 %.2f ms',C.sharedSolve_ms(i)),10,grey);
            end
        case "35"
            for j=1:2
                x=.096+.47*(j-1);
                if j==1,X=A.X.nominal.flow; titleText="常规容量";else,X=A.X.offline.flow;titleText="S3 关闭";end
                a=baseMap(f,R,[x .207 .345 .539]);[val,group]=max(X,[],2); valid=val>0;
                split=sum(X>0,2)>1; lost=B.persons-sum(X,2); missing=lost>0;
                scatter(a,B.x_m(valid),B.y_m(valid),44,colors(group(valid),:),'filled');
                scatter(a,B.x_m(split),B.y_m(split),90,ink,'LineWidth',1.1);
                scatter(a,B.x_m(missing),B.y_m(missing),100,red,'x','LineWidth',1.7);
                for h=1:4
                    c=colors(h,:);if j==2 && h==A.o.shelterStress,c=grey;end
                    scatter(a,S.x_m(h),S.y_m(h),470,c,'s','filled','MarkerEdgeColor','w');
                    text(a,S.x_m(h),S.y_m(h),"S"+h,'Color','w','HorizontalAlignment','center','FontSize',10);
                end
                txt(p,x+.164,.814,titleText+"     /     "+sum(lost)+" 人未分配",12,ink,'center');
            end
            txt(p,.5,.101,'红叉表示至少一人没有名额，灰色方块表示关闭。本例所有建筑均能到达至少一个开放点',10,grey,'center');
    end
    drawnow;
    exportgraphics(f,fullfile(dest,"F"+id+".png"),'Resolution',240);
    exportgraphics(f,fullfile(dest,"F"+id+".pdf"),'ContentType','vector');delete(f);
    prefix="reports/phase8/"+m.run+"/";
    row=table(id,titles(g),string(m.run),prefix+"route.mat | "+prefix+"compare.mat | reports/phase6/"+A.c.parent+"/road.mat",...
        prefix+"F"+id+".png",prefix+"F"+id+".pdf",string(datetime('now','Format','yyyy-MM-dd HH:mm:ss')),...
        "S04 / 合成示例数据 / 种子 "+m.seed,string(m.configHash),"drawRoute",captions(g),status,...
        'VariableNames',{'figure_id','title','source_run_id','data_file','image_file','vector_file','generation_time',...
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





