function [T,U]=mpc_revision(out)
%MPC_REVISION Post hoc test of a damped trend on the same geometry.
% Keep the original control untouched. Rain perturbations are not field data.
root=fileparts(mfilename('fullpath'));old=path;restore=onCleanup(@()path(old));
for d=["evacuation","optimization","people","hydrology"],addpath(fullfile(root,'src',d));end
[R,c,o,P]=routeInputs(root);b=load(fullfile(out,'main.mat'),'o','L');o=b.o;
p=load(fullfile(out,'stress.mat'),'inputs');T=table;U=table;
for tag=["base","rain80","rain120"]
    Q=R;rain=b.L.rain;
    if tag~="base"
        z=p.inputs.(tag);Q.depth_m=z.depth_m;Q.speed_mps=z.speed_mps;Q.stateCode=z.state;rain=z.rain;
        Q.walk_mps=Q.roads.freeSpeed_mps'.*R.cfg.walkFactor(z.state);
        Q.capacity_ppm=Q.roads.capacity_persons_per_min'.*R.cfg.walkFactor(z.state).*R.cfg.widthFactor(z.state);
    end
    H=o.ctrl.horizon_min;K=numel(rain)-H;target=Q.stateCode(H+1:end,:)==4;
    for variant=["hold","linear","damped"]
        v=o;estimate=false(size(target));depth=zeros(size(target));
        if variant=="damped",v.ctrl.damping_min=o.ctrl.trend_min;end
        for k=1:K
            if variant=="hold"
                estimate(k,:)=Q.stateCode(k,:)==4;depth(k,:)=Q.depth_m(k,:);
            else
                F=predictMPC(Q,c,v.ctrl,k,rain);estimate(k,:)=F.closed(:,end)';depth(k,:)=F.h(:,end)';
            end
        end
        row=table(tag,variant,K,mean(abs(sum(target,2)-sum(estimate,2))),...
            nnz(estimate&~target),nnz(~estimate&target),nnz(estimate~=target),...
            mean(abs(depth-Q.depth_m(H+1:end,:)),'all')*1000,...
            'VariableNames',{'storm','model','windows','countMAE','FP','FN','wrongEdges','edgeMAE_mm'});
        T=[T;row]; %#ok<AGROW>
        if variant=="damped"
            L=routeInit(Q,v,"mpc");L.rain=rain;
            [Z,L]=simPeople(Q,P,c,L,true);validateMPC(Q,L,Z);
            U=[U;measureMPC(Z,Q,c,tag)]; %#ok<AGROW>
            raw.(tag)=struct('trace',L.mpc,'sample',mpcSample(Z,Q),'ctrl',v.ctrl); %#ok<AGROW>
        end
    end
end
writetable(T,fullfile(out,'revision.csv'));writetable(U,fullfile(out,'revision_results.csv'));
save(fullfile(out,'revision.mat'),'raw','T','U','-v7');
end
