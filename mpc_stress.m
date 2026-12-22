function T=mpc_stress(out)
%MPC_STRESS Reuse the phase 5 pump run and rerun both rainfall perturbations.
root=fileparts(mfilename('fullpath'));old=path;restore=onCleanup(@()path(old));
for d=["evacuation","optimization","people","hydrology","drainage","roads"],addpath(fullfile(root,'src',d));end
[R,c,o,P]=routeInputs(root);a=load(fullfile(out,'main.mat'),'o');o=a.o;
[city,f,h,d]=drainInputs(root);mesh=waveMesh(city.terrain,h);g=drainGraph(city,d,h);
T=table;inputs=struct;
for tag=["rain80","rain120","pump25","people80"]
    Q=R;A=P;ratio=1;residual=NaN;L=routeInit(Q,o,"mpc"); 
    if tag=="people80"
        stream=RandStream('mt19937ar','Seed',c.seed);
        keep=sort(randperm(stream,height(P),round(.8*height(P))));A=P(keep,:);
        A.id=(1:height(A))';Q.city.buildings.persons=accumarray(A.buildingID,1);
        Q.city.service.assignment=accumarray([A.buildingID,A.destinationShelter],1);
        inputs.keep=keep;
    else
        if tag=="pump25"
            x=load(fullfile(root,'reports','phase5',R.cfg.parent,'pumpLow.mat'),'z');z=x.z;
            assert(all(abs(z.g.pump-.25*g.pump)<1e-8,'all'));
        else
            ratio=.8+.4*double(tag=="rain120");rain=f;
            rain.left=ratio*f.left;rain.right=ratio*f.right;
            z=coupledRun(city.terrain,rain,h,d,g);L.rain=L.rain*ratio;
        end
        residual=max(abs(z.ledger.totalResidual_m3));assert(residual<h.absTol_m3);
        for k=1:numel(R.time_s)
            x=z.frames(:,:,k);[~,~,vel]=waveTransfer(x(:),mesh,h,0);
            [Q.depth_m(k,:),Q.speed_mps(k,:)]=roadMetrics(city,x(:),vel,R.cfg);
        end
        B=roadTimeline(R.time_s,Q.depth_m,Q.speed_mps,R.cfg);
        Q.stateCode=B;Q.walk_mps=R.roads.freeSpeed_mps'.*R.cfg.walkFactor(B);
        Q.capacity_ppm=R.roads.capacity_persons_per_min'.*R.cfg.walkFactor(B).*R.cfg.widthFactor(B);
        inputs.(tag)=struct('rain',L.rain,'depth_m',Q.depth_m,'speed_mps',Q.speed_mps,'state',B,'ledger',z.ledger);
    end
    [Z,L]=simPeople(Q,A,c,L,true);validateMPC(Q,L,Z);
    row=measureMPC(Z,Q,c,tag);row.N=height(A);row.maxResidual_m3=residual;row.rainScale=ratio;
    row.pumpScale=1-.75*double(tag=="pump25");
    T=[T;row];inputs.(tag).output=mpcSample(Z,Q); %#ok<AGROW>
    writetable(T,fullfile(out,'stress.csv'));save(fullfile(out,'stress.mat'),'inputs','T','-v7');disp(row);
end
end
