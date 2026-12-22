function drawTiny(src,dest)
%DRAWTINY Phase 11 figures from archived data. No model fitting.
if nargin<2,dest=src;end
if ~isfolder(dest),mkdir(dest);end
m=jsondecode(fileread(fullfile(src,'run.json')));c=jsondecode(fileread(fullfile(src,'tiny.json')));
key="d"+c.primary+"_s"+c.seeds(1);p=fullfile(src,key);
R=readtable(fullfile(src,'metrics.csv'),'TextType','string');C=readtable(fullfile(p,'curve.csv'));
S=readtable(fullfile(src,'samples.csv'),'TextType','string','Encoding','UTF-8');
Z=load(fullfile(src,'attention.mat'));E=readtable(fullfile(src,'errors.csv'),'TextType','string');
ink=[.055 .17 .255];sea=[0 .405 .425];gold=[.76 .28 .075];grey=[.29 .38 .45];blue=[.245 .345 .665];
rule=[.77 .83 .85];bg=[.925 .96 .955];pal=[sea;blue;gold];
titles=["学习主要发生在什么时候？","验证集的字符困惑度","相同提示词下的六段原始续写","每个字符能看到哪些位置？","增加模型宽度的收益与耗时"];
caps=["同一主模型，每 32 步评估固定训练子集和完整验证集","按非填充目标加权，包含句末标记。右侧另列独立测试集。",...
    "模型输出，非仿真事实。固定种子 25130，保留原始文本，最多续写 36 个字符。",...
    "颜色表示归一化权重，灰色为禁止访问的未来位置。权重不能解释因果关系。",...
    "每个点为一次训练。每次 135168 个目标，CPU 单线程，固定 24 个输入位置。"];
files=[key+"/curve.csv",key+"/curve.csv | errors.csv","samples.csv","attention.mat","metrics.csv | timings_ms.csv"];
field=["step trainLoss valLoss","valPPL accuracy","text temp stage","attention mask tokens","parameters valLoss inference_ms"];
x=["更新步","更新步、字符类别","温度与续写","键位置","可训练参数量"];
y=["交叉熵 nat/目标","困惑度、准确率 %","训练阶段","查询位置","验证交叉熵、前向毫秒"];
expect=["学习后损失下降","同词表困惑度降低","续写更符合语料模板","掩码不允许读取未来","增加宽度可能增加耗时"];
stat=["64 条训练诊断，64 条验证","2816 个验证目标与 2816 个测试目标","每组首个预定种子","第 2 层第 1、4 头","3 个种子等预算"];
observed=["最初 32 步下降最快","数字准确率低于其他正文","高温出现不存在的编号","上三角权重为零","加宽降低损失并增加耗时"];
T=table;
for n=1:5
    id=48+n;f=figure('Visible','off','Color','w','Position',[10 10 1280 720],...
        'DefaultAxesFontName','Microsoft YaHei','DefaultTextFontName','Microsoft YaHei','DefaultTextInterpreter','none');
    p=axes(f,'Position',[0 0 1 1],'Visible','off','XLim',[0 1],'YLim',[0 1]);hold(p,'on');
    rectangle(p,'Position',[.002 .003 .996 .994],'EdgeColor','w','LineWidth',.1);
    lab(p,.04,.94,string(id),19,sea);lab(p,.103,.94,titles(n),18,ink);
    seed="25111";if n==5,seed="25111–25113";end
    lab(p,.96,.94,"RainText-1   /   合成示例数据   /   "+seed,10,grey,'right');
    line(p,[.04 .96],[.888 .888],'Color',rule);
    lab(p,.04,.046,m.run+"    /    MATLAB",9,grey);lab(p,.96,.046,caps(n),10,grey,'right');cb="无";
    switch id
        case 49
            a=panel(f,[.094 .195 .59 .58],"优化器更新步","交叉熵 / nat 每目标字符");
            set(a,'YScale','log','YMinorGrid','off');xlim(a,[-4 390]);ylim(a,[.2 6]);
            yticks(a,[.2 .3 .5 1 2 5]);yticklabels(a,["0.2","0.3","0.5","1","2","5"]);
            xticks(a,0:64:384);
            plot(a,C.step,C.trainLoss,'-o','Color',sea,'LineWidth',2,'MarkerSize',6);
            plot(a,C.step,C.valLoss,'--s','Color',gold,'LineWidth',1.7,'MarkerSize',5);
            legend(a,{'训练子集','独立验证集'},'Location','northeast','Box','off');
            lab(p,.094,.821,"宽度 64    /    2 层    /    4 个头    /    纵轴为对数刻度",11,grey);
            block(p,.729,.217,.229,.56,bg);
            lab(p,.752,.71,"验证交叉熵",13,ink);
            for j=1:3
                k=[1 2 height(C)];i=k(j);v=.614-(j-1)*.14;
                lab(p,.753,v,"第 "+C.step(i)+" 步",10,grey);
                lab(p,.753,v-.062,compose("%.4f",C.valLoss(i)),17,sea);
            end
        case 50
            a=panel(f,[.091 .204 .45 .565],"优化器更新步","验证困惑度 / 无量纲");
            plot(a,C.step,C.valPPL,'-o','Color',sea,'LineWidth',2,'MarkerSize',5);
            set(a,'YScale','log','YMinorGrid','off');ylim(a,[1 200]);xlim(a,[-4 390]);xticks(a,0:64:384);
            yticks(a,[1 2 5 10 20 50 100 200]);yticklabels(a,string([1 2 5 10 20 50 100 200]));
            lab(p,.09,.822,"char-1    /    PPL = exp(交叉熵)    /    对数刻度",11,grey);
            text(a,20,125,compose("%.2f",C.valPPL(1)),'FontSize',11,'Color',ink);
            text(a,375,2.3,compose("%.3f",C.valPPL(end)),'HorizontalAlignment','right','Color',sea,'FontSize',12);
            lab(p,.6,.82,"测试集    /    下一字符准确率",13,ink);
            names=["数字","其他正文","句末标记"];
            for j=1:3
                v=.695-(j-1)*.176;
                lab(p,.6,v,names(j)+"   n = "+E.tokens(j),11,grey);
                lab(p,.946,v,compose("%.1f%%",E.accuracy(j)*100),13,ink,'right');
                col=sea;if j==1,col=gold;end
                block(p,.60,v-.078,.346,.038,[.9 .925 .93]);block(p,.60,v-.078,.346*E.accuracy(j),.038,col);
            end
            lab(p,.60,.206,"0%",10,grey);lab(p,.946,.206,"100%",10,grey,'right');
        case 51
            lab(p,.05,.822,"提示词    模拟记录：",13,sea);
            lab(p,.95,.822,"随机初始化与训练后使用相同的采样随机数",11,grey,'right');
            head=["阶段","温度","续写原文"];pos=[.058 .17 .265];
            for j=1:3,lab(p,pos(j),.731,head(j),11,grey);end
            q=S(S.seed==c.sampleSeed,:);assert(height(q)==6);
            for j=1:6
                v=.649-(j-1)*.091;col=grey;name="训练前";
                if j>3,col=ink;name="训练后";block(p,.043,v-.043,.916,.086,bg);end
                line(p,[.043 .959],v+[.045 .045],'Color',rule);
                lab(p,pos(1),v,name,11,col);lab(p,pos(2),v,compose("%.1f",q.temp(j)),11,col);
                obj=lab(p,pos(3),v,q.text(j),11,col);assert(obj.Extent(1)+obj.Extent(3)<.96);
            end
            lab(p,.05,.107,"核查    /    事件编号只在 001 至 160 之间。模型在高温样例中写出了范围外编号。",11,gold);
        case 52
            cb="注意力权重 0–1";loc=[.087 .522];heads=[1 4];
            for j=1:2
                a=axes(f,'Position',[loc(j) .185 .33 .59],'FontSize',10,'Color',[.865 .89 .9]);
                h=imagesc(a,Z.attention(:,:,heads(j)),[0 1]);set(h,'AlphaData',double(~Z.mask));axis(a,'image');set(a,'Color',[.865 .89 .9]);
                set(a,'XTick',1:14,'YTick',1:14,'XTickLabel',Z.tokens,'YTickLabel',Z.tokens,...
                    'TickLength',[0 0],'TickLabelInterpreter','none','Box','off');xtickangle(a,0);
                colormap(a,interp1([0 .28 .67 1],[.985 .97 .86;.45 .79 .73;.05 .47 .51;.045 .17 .27],linspace(0,1,256)));
                xlabel(a,'键位置  /  从左到右');ylabel(a,'查询位置  /  从上到下');
                title(a,"第 2 层    /    头 "+heads(j),'FontSize',13,'Color',ink);
                text(a,10.7,3.1,"因果掩码",'FontSize',11,'Color',grey,'HorizontalAlignment','center');
            end
            b=colorbar(a,'Position',[.887 .205 .013 .548]);b.Label.String='注意力权重 / 无量纲';
            lab(p,.05,.101,"始  =  序列开始标记    /    验证集首条文本的前 14 个位置",10,grey);
        case 53
            left=[.095 .57];mids=[.28 .755];yl=["验证交叉熵 / nat 每目标","单次前向耗时 / ms"];
            q=R(R.diagonal==0,:);dims=unique(q.width);
            for j=1:2
                a=panel(f,[left(j) .222 .368 .53],"参数量 / 万",yl(j));xlim(a,[0 24]);xticks(a,[0 5 10 15 20]);
                if j==1,ylim(a,[0 .4]);v=q.valLoss;else,ylim(a,[0 max(q.inference_ms)*1.25]);v=q.inference_ms;end
                mu=zeros(1,3);xx=mu;
                for i=1:3
                    idx=q.width==dims(i);xx(i)=mean(q.parameters(idx))/1e4;mu(i)=mean(v(idx));
                end
                plot(a,xx,mu,'-','Color',rule,'LineWidth',1.6);
                for i=1:3
                    idx=q.width==dims(i);scatter(a,xx(i)+[-.32;0;.32],v(idx),45,pal(i,:),'filled');
                    text(a,xx(i),max(v(idx))+.063*diff(ylim(a)),compose("%.3f",mu(i)),'HorizontalAlignment','center','Color',ink,'FontSize',11);
                end
                sub=["相同训练预算","相同输入长度"];lab(p,mids(j),.824,sub(j),13,ink,'center');
            end
            lab(p,.5,.115,"从左至右为宽度 32、64、96    /    标注为三次均值    /    同组点沿横向轻微错开",11,grey,'center');
    end
    drawnow;base="F"+id;
    exportgraphics(f,fullfile(dest,base+".png"),'Resolution',240);
    exportgraphics(f,fullfile(dest,base+".pdf"),'ContentType','vector');delete(f);
    prefix="reports/phase11/"+m.run+"/";
    row=table(id,titles(n),string(m.run),prefix+replace(files(n)," | "," | "+prefix),prefix+base+".png",prefix+base+".pdf",...
        string(datetime('now','Format','yyyy-MM-dd HH:mm:ss')),"RainText-1 / "+seed,string(m.configHash),"drawTiny",caps(n),"GENERATED",...
        titles(n),field(n),"run_tiny + tiny_evaluate",x(n),y(n),cb,"图内直标",stat(n),expect(n),observed(n),"原始输出核查及重算",...
        'VariableNames',{'figure_id','title','source_run_id','data_file','image_file','vector_file','generation_time',...
        'notes','config_hash','plot_function','caption','status','purpose','fields','module','x','y','colorbar','legend','sample','expected','observed','check'});
    T=[T;row]; %#ok<AGROW>
end
writetable(T,fullfile(dest,'figure_manifest.csv'));
end
function a=panel(f,pos,x,y)
a=axes(f,'Position',pos,'FontSize',11,'YGrid','on','GridAlpha',.14,'TickDir','out');hold(a,'on');xlabel(a,x);ylabel(a,y);
end
function v=lab(p,x,y,s,n,col,align)
if nargin<7,align='left';end
v=text(p,x,y,s,'FontSize',n,'Color',col,'HorizontalAlignment',align);if n>12,v.FontWeight='bold';end
end
function block(p,x,y,w,h,c)
rectangle(p,'Position',[x y w h],'FaceColor',c,'EdgeColor','none');
end


