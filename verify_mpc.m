function V=verify_mpc(out)
%VERIFY_MPC Rebuild traces, scores, comparisons and forecasts from source data.
root=fileparts(mfilename('fullpath'));old=path;restore=onCleanup(@()path(old));
for d=["optimization","evacuation","people","hydrology"],addpath(fullfile(root,'src',d));end
m=jsondecode(fileread(fullfile(out,'run.json')));
assert(strcmp(m.configHash,shaRain(fullfile(out,'mpc.json'))) && ...
    strcmp(m.mainHash,shaRain(fullfile(out,'main.mat'))) && strcmp(m.studyHash,shaRain(fullfile(out,'study.mat'))));
[R,c,o]=routeInputs(root);a=load(fullfile(out,'main.mat'));L=a.L;Z=a.Z;
o.ctrl=jsondecode(fileread(fullfile(out,'mpc.json')));assert(isequaln(a.c,c) && isequaln(a.o,o));
V=validateMPC(R,L,Z);agentAudit(Z,R,c);
D=L.mpc;B=routeInit(R,o,"mpc");s=60/c.step_s;
for k=1:numel(D.pick)
    j=(k-1)*s+1;back=zeros(1,height(R.roads));if k>1,back=Z.queue(j-1,:);end
    B.present=D.occupied(:,k);B.demand=D.mass(:,k);B.lag=D.delay(:,k);
    assert(isequal(B.present,Z.occupancy(j,:)'));
    B=routeUpdate(B,R,c,k,back);
end
assert(isequaln(B.mpc,D) && isequal(B.edge,L.edge));
[G,g]=sequenceGA(D.objective,o.ctrl);assert(isequaln(a.G,G) && isequal(a.genes,g));
[T,H,P]=mpcForecastAudit(R,c,o,Z,L);
matchCSV(T,out,'trace.csv');matchCSV(H,out,'candidates.csv');matchCSV(P,out,'paths.csv');
U=load(fullfile(out,'study.mat'));matchCSV(U.U,out,'summary.csv');
assert(isequal(U.U.front,paretoMPC([U.U.person_min U.U.risk_min],U.U.sameInputs)));
for i=1:height(U.U)
    x=U.U(i,:);z=U.D.(x.arm);
    assert(x.arrived==nnz(isfinite(z.arrival_s)) && abs(x.risk_min-sum(z.risk))<1e-6 ...
        && abs(x.road_km-sum(z.metres)/1000)<1e-6 && all(z.occupancy<=R.city.shelters.capacity','all'));
end
[A,Y]=verify_mpc_pairs(fullfile(root,'reports','phase9',m.parent));matchCSV(A,out,'statistics.csv');matchCSV(Y,out,'paired.csv');
if isfile(fullfile(out,'stress.mat'))
    q=load(fullfile(out,'stress.mat'));matchCSV(q.T,out,'stress.csv');assert(height(q.T)==4);
    for i=1:4
        z=q.inputs.(q.T.arm(i)).output;
        assert(all(sum(z.counts,2)==q.T.N(i)) && nnz(isfinite(z.arrival_s))==q.T.arrived(i));
    end
end
disp(V);fprintf('Replay passed. %d tests recorded, %d paired observations.\n',m.tests,height(Y));
end
function matchCSV(T,out,name)
q=readtable(fullfile(out,name),'TextType','string');assert(isequal(size(T),size(q)));
for j=1:width(T)
    x=T{:,j};y=q{:,j};
    if isstring(x),assert(isequal(x,string(y)),name);
    else,assert(all((abs(double(x)-double(y))<1e-6) | (x==y) | (isnan(x)&isnan(y))),name);end
end
end
