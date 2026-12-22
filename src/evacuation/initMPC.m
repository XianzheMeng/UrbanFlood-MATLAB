function L=initMPC(L,R)
%INITMPC Per-run memory. A row is a node/shelter pair, not a building.
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
if ~isfield(L.opt,'ctrl')
    L.opt.ctrl=jsondecode(fileread(fullfile(root,'config','mpc.json')));
end
a=L.opt.ctrl; assert(all(a.scales>0) && all(a.weights>=0) && a.horizon_min>=1);
cfg=jsondecode(fileread(fullfile(root,'config','rain.json')));
spec=cfg.scenarios(string({cfg.scenarios.id})==string(a.scenario));
L.rain=rainAt(rainProfile(spec.profile),R.time_s);
B=R.city.buildings; S=R.city.shelters; A=R.city.service.assignment;
D=sparse(B.exitNode,(1:height(B))',1,L.n,height(B))*A;
L.demand=D(:);L.present=S.occupied;L.lag=zeros(size(L.demand));
K=numel(R.time_s)-1; n=numel(L.demand);J=5;
L.mpc=struct('names',["distance","risk","queue","window","progressive"],...
    'selected',strings(K,1),'pick',zeros(K,1),'score',inf(K,1),'objective',inf(K,J),...
    'feasible',zeros(K,J),'valid',false(K,J),'reason',strings(K,J),'metrics',nan(K,J,8),...
    'mass',zeros(n,K),'delay',zeros(n,K),'occupied',zeros(height(S),K),...
    'candidateEdge',zeros(n,J,K,'uint16'),'candidateNext',zeros(n,J,K,'uint16'),...
    'rain',nan(K,a.horizon_min),'depth',nan(K,a.horizon_min),'closed',nan(K,a.horizon_min),...
    'arrivals',zeros(K,J),'lag_s',zeros(K,1));
end

