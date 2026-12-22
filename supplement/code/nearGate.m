function nearGate
%NEARGATE Five matched populations around the discontinuity. No seed selection.
home=fileparts(fileparts(mfilename('fullpath')));d=fullfile(home,'data');
controls=readtable(fullfile(fileparts(home),'paper','data','pairs12.csv'));
getrun=@(id,mm,s)load(fullfile(d,sprintf('H%d_%d_%d.mat',id,mm,s)));
M=zeros(15,10);j=0;
for mm=[249 250 251]
    for seed=24108:24112
        a=getrun(2,mm,seed);b=getrun(4,mm,seed);
        assert(isequal(a.P,b.P));
        z=getrun(12,mm,seed);assert(isequal(a.P,z.P));
        off=z.D.arrived;r=z.D.risk;u=z.D.total/height(a.P);
        if mm==250
            z=controls(controls.seed==seed,:);assert(height(z)==1);
            assert(max(abs([off r u]-[z.arrived z.risk_pp z.restricted_min]))<1e-5);
        end
        j=j+1;M(j,:)=[seed mm a.D.arrived b.D.arrived off a.D.arrived-b.D.arrived ...
            off-b.D.arrived r-b.D.risk u-b.D.total/10925 b.D.wait-a.D.wait];
    end
end
T=array2table(M,'VariableNames',{'seed','mm','uniform','moving','off','extraUnfinished',...
    'netGain','riskChange','timeChange','queueDelta'});
writetable(T,fullfile(d,'near_gate.csv'));
S=zeros(3,9);
for k=1:3
    mm=248+k;X=T(T.mm==mm,:);y=X.netGain;
    S(k,:)=[mm mean(X.extraUnfinished) min(X.extraUnfinished) max(X.extraUnfinished) ...
        mean(y) min(y) max(y) mean(X.riskChange) mean(X.timeChange)];
end
U=array2table(S,'VariableNames',{'mm','meanExtra','minExtra','maxExtra','meanGain','minGain','maxGain','riskChange','timeChange'});
writetable(U,fullfile(d,'near_summary.csv'));disp(U)
end

