function [D,G]=people_diagnostics(src)
%PEOPLE_DIAGNOSTICS Matched outcomes and last event on discordant trajectories.
a=load(fullfile(src,'people.mat'),'dynamic','fixed','paired'); p=a.paired;
both=p.dynamic & p.fixed;
lost=~p.dynamic & p.fixed; gained=p.dynamic & ~p.fixed;
v=(p.dynamic_s(both)-p.fixed_s(both))/60;
D=table(nnz(both),nnz(lost),nnz(gained),nnz(~p.dynamic & ~p.fixed),mean(v),...
    nnz(v<0),nnz(v==0),nnz(v>0),nnz(p.revisitedNode),...
    'VariableNames',{'both','fixedOnly','dynamicOnly','neither','meanChange_min','faster','equal','slower','revisit'});
e=a.dynamic.events; G=e(e.to==8 & lost(e.id),:);
G.shelter=p.shelter(G.id);G.fixed_s=p.fixed_s(G.id);
assert(height(G)==nnz(lost) && D.both+D.fixedOnly+D.dynamicOnly+D.neither==height(p));
disp(D);disp([nnz(G.from==6 & G.edgeID==25),nnz(G.from==6 & G.edgeID==7),nnz(G.from==3)]);
end
