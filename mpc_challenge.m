function [S,Y]=mpc_challenge(out)
%MPC_CHALLENGE Compare against previously reported time-window alternatives.
% Same people and storm. 'combo' also changes reservation, so it is a package.
root=fileparts(mfilename('fullpath'));m=jsondecode(fileread(fullfile(out,'run.json')));
p=fullfile(root,'reports','phase8','B08_20261218_112326_967');
q=fullfile(root,'reports','phase8','C08_20261218_113316_733');
verify_route_pairs(p);route_combination(p,q);
a=load(fullfile(out,'main.mat'),'c','L','o');c=a.c;Y=table;S=table;
fields=["arrived","person_min","mean_min","p95_min","risk_pp","common_min"];
for seed=a.o.ctrl.firstSeed:a.o.ctrl.lastSeed
    file="seed_"+seed+".mat";z=load(fullfile(root,'reports','phase9',m.parent,file));
    b=load(fullfile(p,file));d=load(fullfile(q,"combo_"+seed+".mat"));x=z.raw.mpc;
    assert(isequal(b.raw.window.dest,x.dest) && isequal(b.raw.window.id,z.P.id,d.z.id));
    for name=["window","combo"]
        if name=="window",v=b.raw.window.arrival_s;r=b.raw.window.risk;
        else,v=d.z.arrival;r=d.z.risk;end
        u=x.arrival_s;common=isfinite(u)&isfinite(v);
        delta=stats(u,x.risk,c)-stats(v,r,c);delta(6)=mean(u(common)-v(common))/60;
        Y=[Y;[table(seed,name,nnz(common),'VariableNames',{'seed','reference','common'}),...
            array2table(delta,'VariableNames',fields)]]; %#ok<AGROW>
    end
end
for name=["window","combo"]
    for field=fields
        x=Y.(field)(Y.reference==name);assert(numel(x)==30);mu=mean(x);h=2.0452296421327*std(x)/sqrt(30);
        S=[S;table(name,field,mu,mu-h,mu+h,nnz(x>0),nnz(x<0),...
            'VariableNames',{'reference','metric','delta','lo95','hi95','positive','negative'})]; %#ok<AGROW>
    end
end
writetable(S,fullfile(out,'challenge.csv'));writetable(Y,fullfile(out,'challenge_seed.csv'));
end
function x=stats(t,r,c)
ok=isfinite(t);v=(t(ok)-c.alarm_s)/60;t(~ok)=7200;
x=[nnz(ok),sum(t-c.alarm_s)/60,mean(v),quantile(v,.95),mean(r)];
end
