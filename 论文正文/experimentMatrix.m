function experimentMatrix
%EXPERIMENTMATRIX Confirm the comparison arms and draw the factor matrix.
oldFigurePath=path; fontPathGuard=onCleanup(@()path(oldFigurePath));
addpath(fullfile(fileparts(fileparts(mfilename('fullpath'))),'src','visualization'));
here=fileparts(mfilename('fullpath'));root=fileparts(here);
out=fullfile(here,'插图');p=fullfile(root,'paper','data');
rd=@(n)readtable(fullfile(p,n+".csv"),'TextType','string');
P=rd("plan");H=rd("population");S=rd("shelters");A=rd("paired");
assert(height(P)==12 && isequal(P.storm(1:5),(1:5)') && all(P.storm(6:12)==4));
assert(isequal(P.pumpPct([6 7 4 8])',[0 25 100 150]) && P.disabled(12)==13)
assert(isequal(P.tank_m3([9 10 11 4])',[220 550 1100 2200]))
assert(isequal(H.population',[5463 8194 10925]) && height(S)==8 && isequal(unique(S.sites)',1:4))
assert(numel(unique(A.arm))==5 && numel(unique(A.seed))==30 && height(A)==150)
g=rd("grid");assert(any(g.dx_m==5)&&any(g.dx_m==10))
for k=1:12
    Q=rd("H"+k);assert(height(Q)==121 && Q.minute(121)==120);
end
V=[P.storm(1:5)~=4 zeros(5,5);0 0 1 0 0 0;0 0 1 0 0 0;0 0 1 0 0 0;...
   0 0 0 1 0 0;0 0 0 0 1 0;0 0 0 0 0 1;0 2 0 0 0 0];
labels=["恒定雨","单峰雨","双峰雨","移动雨带（参照）","长历时雨","额定泵量","调蓄容积","停用单口","人口规模","避难点布局","五种策略","网格细化"];
writetable(addvars(array2table(V,'VariableNames',{'rain','terrainGrid','drainage','population','shelters','algorithm'}),labels','Before',1,'NewVariableNames','comparison'),fullfile(here,'试验矩阵.csv'),'Encoding','UTF-8');
f=figure('Visible','off','Color','white','Position',[50 50 1040 506]);
ax=axes(f,'Position',[.23 .06 .75 .84],'FontName','宋体','FontSize',14);
imagesc(ax,V,[0 2]);colormap(ax,[.93 .95 .95;.08 .4 .38;.24 .38 .57]);xticks(ax,1:6);yticks(ax,1:12);yticklabels(ax,labels);
xticklabels(ax,{'降雨','地形网格','排水','人口','避难点','算法'});ax.XAxisLocation='top';ax.TickLength=[0 0];box(ax,'off')
for j=1:12
    for k=1:6
        if V(j,k)==0,continue;end
        txt='改变';if V(j,k)==2,txt='细化';end
        text(ax,k,j,txt,'FontName','宋体','FontSize',13,'Color','w','HorizontalAlignment','center');
    end
end
for k=1:11,yline(ax,k+.5,'w','LineWidth',1.8);end
for k=1:5,xline(ax,k+.5,'w','LineWidth',1.8);end
manuscriptFonts(f);drawnow;exportgraphics(f,fullfile(out,'matrix.png'),'Resolution',210)
exportgraphics(f,fullfile(out,'matrix.pdf'),'ContentType','vector');close(f)
end

