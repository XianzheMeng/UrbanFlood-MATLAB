function manuscriptFonts(obj)
%MANUSCRIPTFONTS Use the same two installed typefaces for charts and UI axes.
% Keep automatic tick positions, number formats and scale factors intact.
zh='宋体'; en='Times New Roman';
if isgraphics(obj,'figure')
    for axesHandle=reshape(findall(obj,'Type','axes'),1,[])
        manuscriptFonts(axesHandle);
    end
    return
end
ax=obj;
ax.FontName=en;
for side=["X","Y"]
    rule=ax.(side+"Axis");
    if strcmp(rule.TickLabelsMode,'manual')
        names=string(rule.TickLabels);
        if any(containsChinese(names))
            rule.FontName=zh;
            if strcmp(ax.TickLabelInterpreter,'tex')
                rule.TickLabels=mixedText(names);
            end
        end
    end
end
for item=reshape(findall(ax,'Type','text'),1,[])
    setTextFont(item)
end
for item=[ax.XLabel ax.YLabel ax.Title]
    setTextFont(item)
end
if ~isempty(ax.Legend)
    lg=ax.Legend;lg.FontName=zh;
    if strcmp(lg.Interpreter,'tex'),lg.String=cellstr(mixedText(string(lg.String)));end
end
if ~isempty(ax.Colorbar)
    cb=ax.Colorbar;cb.FontName=en;setTextFont(cb.Label)
end

function setTextFont(item)
    s=string(item.String);
    if isempty(s)||all(strlength(s)==0),return;end
    if any(containsChinese(s))
        item.FontName=zh;
        if strcmp(item.Interpreter,'tex')
            item.String=mixedText(s);
        end
    else
        item.FontName=en;
    end
end

function tf=containsChinese(s)
    tf=~cellfun(@isempty,regexp(cellstr(s),'[一-鿿，。（）％、]','once'));
end

function s=mixedText(s)
    % Limit switches to Latin letters, numeric values and their units.
    for n=1:numel(s)
        if contains(s(n),'\fontname') || strlength(s(n))==0,continue;end
        s(n)=regexprep(s(n),'([A-Za-z0-9]+(?:[./][0-9A-Za-z]+)*[%²³]?)','{\\fontname{Times New Roman}$1}');
    end
end
end
