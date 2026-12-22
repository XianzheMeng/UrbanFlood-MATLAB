function pairedStudy(out)
%PAIREDSTUDY Reuse hydraulic fields (there is no pedestrian-to-water feedback).
% All comparison arms use the same person records. Only forecast logic can
% read R, and it indexes k or earlier. Case 4 also checks archived results.
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));addpath(genpath(fullfile(root,'src')));
B=studyInputs(root);c=B.person;
archive=readtable(fullfile(root,'reports','phase9','M09_20261218_143221_262','paired.csv'),'TextType','string');
archive=archive(archive.arm=="mpc",:);
for id=[2 4 12]
    if ~isfile(fullfile(out,"H"+id+".mat")),continue;end
    a=load(fullfile(out,"H"+id+".mat"),'R');R=a.R;
    cfg=B.opt;cfg.ctrl.scenario='S04';if id==2,cfg.ctrl.scenario='S02';end
    if id==4
        c.seed=24107;
        if isfile(fullfile(out,"shelters.csv"))&&height(readtable(fullfile(out,"shelters.csv")))==8,continue;end
        for z=1:3
            fraction=[.50 .75 1];P=B.P;q=randperm(RandStream('mt19937ar','Seed',54107),height(P));
            P=P(sort(q(1:round(height(P)*fraction(z)))),:);P.id=(1:height(P))';
            row=trial(R,P,c,cfg);row.fraction=fraction(z);
            if z==1,T=row;else,T=[T;row];end %#ok<AGROW>
        end
        assert(T.arrived(end)==10766);writetable(T,fullfile(out,'population.csv'));
        % Fixed nested order, two resource constraints. Those without a bed
        % stay unassigned and enter the denominator once, never arrive.
        U=table;order=[1 25 5 21];
        for m=1:4
            for regime=1:2
                S=R.city.shelters;active=ismember(S.node,order(1:m));
                budget=[11800 2950*m];cap=zeros(4,1);cap(active)=floor(budget(regime)/m);
                cap(1)=cap(1)+budget(regime)-sum(cap);
                R2=R;R2.city.shelters.capacity=cap;
                [P,~,info]=routeReserve(R2,B.P,"flow");P=P(P.destinationShelter>0,:);P.id=(1:height(P))';
                assert(height(P)+sum(info.missing)==height(B.P));
                % Keep nodes in graph, remove unavailable destinations.
                R2.city.shelters=R2.city.shelters(active,:);
                R2.city.service.assignment=R.city.service.assignment(:,active);
                indices=cumsum(active);P.destinationShelter=indices(P.destinationShelter);
                row=trial(R2,P,c,cfg);row.sites=m;row.budget=budget(regime);row.regime=regime;
                row.noBed=sum(info.missing);row.unfinished=height(B.P)-row.arrived;
                U=[U;row];writetable(U,fullfile(out,'shelters.csv')); %#ok<AGROW>
            end
        end
        continue
    end
    file=fullfile(out,"pairs"+id+".csv");T=table;
    if isfile(file),T=readtable(file);end
    for seed=[24107 24108:24137]
        if height(T)>0&&any(T.seed==seed),continue;end
        c.seed=seed;P=spawnPeople(R,c);
        row=trial(R,P,c,cfg);row.seed=seed;
        if seed==24107
            expected=[10893 10778];assert(row.arrived==expected(1+(id==12)));
        else
            ref=archive(archive.seed==seed,:);assert(height(ref)==1);
        end
        T=[T;row];writetable(T,file);disp([id seed row.arrived row.risk_pp]); %#ok<AGROW>
    end
end
end
function row=trial(R,P,c,cfg)
L=routeInit(R,cfg,"mpc");[Z,~]=simPeople(R,P,c,L,true);
assert(all(Z.admitted<=Z.slots,'all')&&all(sum(Z.counts,2)==height(P)));
s=agentStats(Z,c);row=s(:,{'population','arrived','unresolved','mean_min','p95_min','queue_person_min'});
row.risk_pp=s.risk_min/height(P);row.queuePeak=max(Z.counts(1:6:end,4));row.blockedPeak=max(Z.counts(1:6:end,6));
t=Z.P.arrivalTime_s;t(~isfinite(t))=7200;row.restricted_min=mean(t-600)/60;
end

