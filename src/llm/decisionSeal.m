function decisionSeal(root,out)
%DECISIONSEAL Record local source and run artifacts using portable paths.
files=[dir(fullfile(root,'src','llm','**','*.m'));dir(fullfile(root,'src','visualization','drawDecision.m'));...
    dir(fullfile(root,'decision_micro.m'));dir(fullfile(root,'*decision.m'));dir(fullfile(root,'tests','unit','testDecision.m'));dir(fullfile(out,'**','*'))];
files=files(~[files.isdir]);T=table;
for i=1:numel(files)
    f=fullfile(files(i).folder,files(i).name);
    rel=replace(extractAfter(string(f),strlength(string(root))+1),"\","/");
    T=[T;table(rel,string(shaRain(f)),'VariableNames',{'file','sha256'})]; %#ok<AGROW>
end
writetable(T,fullfile(out,'sha256.csv'));
end


