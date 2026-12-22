function app_inlet_audit(out)
%APP_INLET_AUDIT Pair by person ID, keeping the random population identical.
root=fileparts(mfilename('fullpath'));addpath(genpath(fullfile(root,'src')));
B=liveSetup(root);a=liveInit(B,"S04",100,100,0);b=liveInit(B,"S04",100,100,13);
road=table;flux=zeros(121,9);
for j=1:121
    if j>1,a=liveAdvance(a,B);b=liveAdvance(b,B);end
    diff=find(a.R.stateCode(j,:)~=b.R.stateCode(j,:));
    for e=diff(:)'
        road=[road;table(j-1,e,a.R.stateCode(j,e),b.R.stateCode(j,e),a.R.depth_m(j,e),b.R.depth_m(j,e),...
            'VariableNames',{'minute','edge','baseState','offState','base_m','off_m'})]; %#ok<AGROW>
    end
    flux(j,:)=[j-1 a.total(4:6) b.total(4:6) a.counts(5) b.counts(5)];
end
A=a.people.state==5;C=b.people.state==5;
T=table((1:numel(A))',A,C,a.people.edge,b.people.edge,'VariableNames',{'row','baseArrived','offArrived','baseEdge','offEdge'});
assert(nnz(C&~A)-nnz(A&~C)==12);
writetable(T,fullfile(out,'paired.csv'));writetable(road,fullfile(out,'roads.csv'));
writetable(array2table(flux,'VariableNames',{'min','capture','pump','surcharge','offCapture','offPump','offSurcharge','arrived','offArrived'}),fullfile(out,'flux.csv'));
end
