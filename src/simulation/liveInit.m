function X=liveInit(B,scenario,pump,capacity,inlet)
%LIVEINIT Build an independent run. Changes are accepted only at reset.
ids=string({B.rain.scenarios.id});scenario=string(scenario);
assert(isscalar(scenario)&&any(ids==scenario),'UI:Scenario','场景须为 S01 至 S05');
validateattributes(pump,{'double'},{'scalar','integer','>=',0,'<=',150});
validateattributes(capacity,{'double'},{'scalar','integer','>=',50,'<=',150});
validateattributes(inlet,{'double'},{'scalar','integer','>=',0,'<=',25});
spec=B.rain.scenarios(ids==scenario);
X.f=buildRain(spec,B.rain,B.city.terrain);X.g=B.g;X.g.pump=B.g.pump*pump/100;
if inlet>0,X.g.open(inlet)=0;end
X.settings=struct('scenario',scenario,'pumpPercent',pump,'roadPercent',capacity,'inletOff',inlet);
X.h=zeros(numel(B.city.terrain.Z),1);X.v=zeros(26,1);X.on=false;X.total=zeros(1,7);
X.time=0;X.k=1;X.error=0;X.q=zeros(26,1);X.changed=zeros(1,height(B.city.roads));
R=struct('city',B.city,'roads',B.city.roads,'cfg',B.roads,'time_s',(0:60:B.c.end_s)');
R.stateNames=string(R.cfg.states);K=numel(R.time_s);
for key=["stateCode","depth_m","speed_mps","capacity_ppm","walk_mps"]
    R.(key)=zeros(K,height(R.roads));
end
X.R=R;X.opt=B.opt;X.opt.ctrl.scenario=char(scenario);
X.L=routeInit(R,X.opt,"mpc");X.L.rain=rainAt(X.f.p,R.time_s);
N=height(B.P);zero=zeros(N,1);
X.people=struct('node',zero,'edge',zero,'pos',zero,'state',ones(N,1),'since',inf(N,1),...
    'nextNode',zero,'waiting',zero,'risk',zero,'backlog',zeros(1,height(R.roads)));
X.track=zeros(K,13);X=liveRoad(X,B);X.before=X.people;
X=livePeople(X,B,0,0);
end
