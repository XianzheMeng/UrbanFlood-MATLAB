function drawTwin(ax,page,s,stats,curve,metric)
%DRAWTWIN Render only the selected view from an immutable value snapshot.
ink=[0 0 0];paper=[1 1 1];mid=[.32 .37 .40];
% Identical water scale for all minutes. Redundant symbols support print.
blue=[.16 .37 .58];teal=[.05 .42 .36];ochre=[.74 .42 .08];
rust=[.72 .22 .11];red=[.59 .055 .11];
water=interp1([0 .04 .15 .4 1],[1 1 1;.84 .94 .98;.51 .78 .90;.16 .51 .73;.05 .19 .38],linspace(0,1,256));
C=s.city;t=C.terrain;N=C.nodes;r=C.roads;T=s.track;time=T(:,1);
% Keep the layout-managed position and colorbar when refreshing a tab.
cla(ax);ax.FontName='Times New Roman';ax.FontSize=14;ax.BackgroundColor=paper;ax.Color=paper;
ax.XColor=ink;ax.YColor=ink;ax.Box='off';ax.GridAlpha=.14;hold(ax,'on');
if page<=4
    if page==1 || page==3
        imagesc(ax,t.xCenters,t.yCenters,s.depth,[0 .8]);
        colormap(ax,water);cb=colorbar(ax);cb.Label.String='地表水深 / m    ≥ 0.80 饱和';
    elseif page==2
        imagesc(ax,t.xCenters,t.yCenters,t.Z);colormap(ax,interp1([0 .5 1],[.78 .87 .79;.98 .95 .83;.76 .58 .40],linspace(0,1,128)));
        cb=colorbar(ax);cb.Label.String='地面高程 / m';
    end
    if page~=4
        b=C.buildings;
        for i=1:height(b)
            rectangle(ax,'Position',[b.west_m(i) b.south_m(i) b.width_m(i) b.height_m(i)],...
                'FaceColor',[.95 .95 .95],'EdgeColor',[.48 .48 .48]);
        end
        if page==1||page==2
            colors=[mid;ochre;rust;red];style=["-" "-" "--" ":"];
            widths=[.85 2.2 2 1.6];
            for j=1:4
                use=s.roadState==j;u=r.fromNode(use);v=r.toNode(use);
                x=[N.x_m(u) N.x_m(v) nan(size(u))]';y=[N.y_m(u) N.y_m(v) nan(size(u))]';
                if j>1
                    line(ax,x(:),y(:),'Color',paper,'LineWidth',widths(j)+1.5);
                end
                line(ax,x(:),y(:),'Color',colors(j,:),'LineStyle',style(j),'LineWidth',widths(j));
                if j==4 && any(use)
                    xm=(N.x_m(u)+N.x_m(v))/2;ym=(N.y_m(u)+N.y_m(v))/2;
                    plot(ax,xm,ym,'wx','LineWidth',4,'MarkerSize',11);
                    plot(ax,xm,ym,'x','Color',red,'LineWidth',2.2,'MarkerSize',10);
                end
            end
            sh=C.shelters;scatter(ax,sh.x_m,sh.y_m,105,'d','filled','MarkerFaceColor',teal,'MarkerEdgeColor','w');
        end
    else
        D=C.drains;E=C.pipes;
        for i=1:height(E)
            u=E.from(i);v=E.to(i);if s.flow(i)<0,tmp=u;u=v;v=tmp;end
            x=D.x_m([u v]);y=D.y_m([u v]);
            plot(ax,x,y,'Color',[.68 .68 .68],'LineWidth',.9);
            if abs(s.flow(i))>1e-8
                quiver(ax,x(1),y(1),diff(x)*.85,diff(y)*.85,0,'Color',blue,...
                    'LineWidth',1+3*min(1,abs(s.flow(i))),'MaxHeadSize',.5);
            end
        end
        scatter(ax,D.x_m(1:25),D.y_m(1:25),78,100*s.storage(1:25)./s.capacity(1:25),'filled','MarkerEdgeColor',ink);
        scatter(ax,D.x_m(26),D.y_m(26),105,'s','filled','MarkerFaceColor',teal);
        scatter(ax,D.x_m(27),D.y_m(27),100,'v','filled','MarkerFaceColor',blue);
        if s.settings.inletOff>0
            i=s.settings.inletOff;plot(ax,D.x_m(i),D.y_m(i),'x','Color',red,'MarkerSize',14,'LineWidth',2);
        end
        colormap(ax,water);clim(ax,[0 100]);cb=colorbar(ax);cb.Label.String='雨水口蓄量占比 / %';
    end
    axis(ax,'square');set(ax,'YDir','normal','XLim',[0 1000],'YLim',[0 1000]);
    if page==4,xlim(ax,[-35 1035]);ylim(ax,[-35 1035]);end
    xlabel(ax,'东向 / m');ylabel(ax,'北向 / m');
    txt=["道路状态与地表水深","城区高程与设施","地表水深与建筑轮廓","管网瞬时流向与节点蓄量"];
    title(ax,txt(page)+"    /    "+s.time_s/60+" min");
elseif page==5
    plot(ax,time,T(:,6),'LineWidth',2.2,'Color',teal);
    plot(ax,time,T(:,7),'--','LineWidth',1.8,'Color',ochre);
    plot(ax,time,T(:,8),':','LineWidth',2,'Color',rust);
    grid(ax,'on');xlim(ax,[0 120]);ylim(ax,[0 s.population*1.03]);
    xlabel(ax,'仿真时间 / min');ylabel(ax,'人数 / 人');title(ax,'疏散进度    /    分钟快照');
    legend(ax,{'已到达','排队','受阻'},'Location','northwest','Box','off');
elseif page==6
    bars=bar(ax,1:5,s.scores,.53,'FaceColor','flat','EdgeColor','none');
    palette=repmat([.49 .66 .78],5,1);
    if any(s.valid)
        costs=s.scores;costs(~s.valid)=Inf;
        palette(costs==min(costs),:)=repmat(teal,nnz(costs==min(costs)),1);
    end
    bars.CData=palette;
    if any(s.valid),ylim(ax,[0 1.18*max(.01,max(s.scores(s.valid)))]);end
    for j=find(s.valid(:))'
        text(ax,j,s.scores(j),sprintf('%.4f',s.scores(j)),'VerticalAlignment','bottom',...
            'HorizontalAlignment','center','Color',ink,'FontName','Times New Roman','FontSize',13);
    end
    xticks(ax,1:5);
    xticklabels(ax,{'距离','风险','排队','时间窗','渐进'});ylabel(ax,'综合代价 / 无量纲');
    title(ax,'候选方案    /    可行项中代价越低越好');grid(ax,'on');xlim(ax,[.4 5.6]);
    for i=1:5
        if ~s.valid(i),text(ax,i,.05*max(ylim(ax)),"未评分",'HorizontalAlignment','center','VerticalAlignment','bottom','Color',ink);end
    end
elseif page==7
    arms=["fixed","distance","risk","greedy","mpc"];v=zeros(5,3);
    for i=1:5
        q=stats(stats.arm==arms(i)&stats.metric==metric,:);
        v(i,:)=[q.mean q.lo95 q.hi95];
    end
    errorbar(ax,1:5,v(:,1),v(:,1)-v(:,2),v(:,3)-v(:,1),'o','Color',blue,'LineStyle','none',...
        'LineWidth',1.6,'MarkerSize',7,'MarkerFaceColor',teal);xlim(ax,[.5 5.5]);grid(ax,'on');
    xticks(ax,1:5);xticklabels(ax,{'固定','距离','风险','贪心','MPC'});
    ax.YAxis.Exponent=0;
    tags=["累计到达 / 人","平均时间 / min","风险 / 加权分钟每人"];
    ylabel(ax,tags(["arrived","mean_min","risk_pp"]==metric));title(ax,'历史实验    /    均值与 95% 区间');
elseif page==8
    plot(ax,curve.step,curve.trainLoss,'-o','Color',blue,'LineWidth',1.8);
    plot(ax,curve.step,curve.valLoss,'--s','MarkerFaceColor',paper,'Color',rust,'LineWidth',1.6);
    set(ax,'YScale','log','YMinorGrid','off');
    ylim(ax,[min(.2,min([curve.trainLoss;curve.valLoss])*.92) max(6,max([curve.trainLoss;curve.valLoss])*1.08)]);yticks(ax,[.2 .3 .5 1 2 3 5]);yticklabels(ax,{'0.2','0.3','0.5','1','2','3','5'});grid(ax,'on');xlabel(ax,'优化器更新步');
    ylabel(ax,'交叉熵 / nat 每目标');title(ax,'本地文本生成    /    对数刻度');
    legend(ax,{'训练子集','验证集'},'Location','northeast','Box','off');
end
ax.Title.Color=ink;ax.Title.FontSize=16;ax.Title.FontWeight='normal';
if page<=4
    cb.Color=ink;cb.Label.Color=ink;cb.FontSize=13;
elseif page==5||page==8
    ax.Legend.TextColor=ink;ax.Legend.Color=paper;
end
manuscriptFonts(ax);
end
