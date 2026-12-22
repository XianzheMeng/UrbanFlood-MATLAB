function X=livePeople(X,B,offset,override)
%LIVEPEOPLE Restartable form of simPeople, sample before each movement.
k=X.k;now=X.time+offset;R=X.R;r=R.roads;P=B.P;c=B.person;dt=c.step_s;
p=X.people;node=p.node;edge=p.edge;pos=p.pos;state=p.state;waiting=p.waiting;
dest=P.destinationShelter;S=R.city.shelters;N=height(P);H=height(S);
accessDone=state==3 & node==0 & pos>=P.access_m;
node(accessDone)=P.originNode(accessDone);pos(accessDone)=0;
at=find(edge>0);done=at(pos(at)>=r.length_m(edge(at)));
node(done)=p.nextNode(done);edge(done)=0;pos(done)=0;
arrived=node==S.node(dest)&edge==0&state~=5&state~=7;
state(arrived)=5;waiting(arrived)=0;
if now>=c.alarm_s,state(state==1)=2;end
state(state==2&now>=c.alarm_s+P.responseDelay_s)=3;
assert(isempty(c.rescueID),'UI:Rescue','当前实时模式不支持外加救援事件');
occ=accumarray(dest(state==5),1,[H 1]);
if k<=120
    L=X.L;
    if offset==0
        a=node;lag=zeros(N,1);access=a==0;moving=edge>0;
        a(access)=P.originNode(access);a(moving)=p.nextNode(moving);
        lag(access)=max(0,c.alarm_s+P.responseDelay_s(access)-now)+...
            max(0,P.access_m(access)-pos(access))./P.speed_mps(access);
        vel=reshape(R.walk_mps(k,edge(moving)),[],1).*P.speed_mps(moving)/c.reference_mps;
        lag(moving)=(r.length_m(edge(moving))-pos(moving))./max(eps,vel);
        active=state~=5&state~=7;idx=a(active)+L.n*(dest(active)-1);
        L.demand=accumarray(idx,1,[L.n*H 1]);
        L.lag=accumarray(idx,min(L.opt.ctrl.penalty_s,lag(active)),[L.n*H 1])./max(1,L.demand);
        L.present=occ;
        if override==0
            L=routeUpdate(L,R,c,k,p.backlog);
        else
            M=L.mpc;E=double(M.candidateEdge(:,override,k));V=double(M.candidateNext(:,override,k));
            [ok,why]=checkPlan(R,k,E,V,L.demand,occ);assert(ok,'UI:Plan','%s',why);
            L.edge(:,k)=E;L.next(:,k)=V;
        end
        X.L=L;
    end
    on=find(edge>0&state~=7);state(on)=3;state(on(R.stateCode(k,edge(on))==4))=6;
    at=find(node>0&edge==0&state~=5&state~=7);key=node(at)+L.n*(dest(at)-1);
    chosen=L.edge(key,k);p.since(at(waiting(at)~=chosen|isinf(p.since(at))))=now;
    waiting(at)=chosen;p.nextNode(at)=L.next(key,k);state(at)=4;
    state(at(chosen==0|reshape(R.stateCode(k,max(1,chosen)),[],1)==4))=6;
    cap=agentSlots(R.capacity_ppm(k,:),dt,mod(now,60));gate=agentQueue(waiting,p.since,P.tie,cap);
    assert(~any(state(gate)==6));edge(gate)=waiting(gate);waiting(gate)=0;p.since(gate)=inf;
    state(gate)=3;p.backlog=accumarray(waiting(waiting>0),1,[height(r) 1])';
else
    state(state~=5&state~=7)=8;
end
counts=accumarray(state,1,[8 1])';assert(sum(counts)==N&&all(occ<=S.capacity));
if offset==0
    X.counts=counts;X.occupancy=occ;X.risk=sum(p.risk);
    X.track(k,:)=[now/60 X.L.rain(k) max(X.h) sum(X.v) X.total(5) counts(5) counts(4) ...
        counts(6) counts(8) X.risk nnz(R.stateCode(k,:)==4) X.error X.v(26)];
end
if k<=120
    access=state==3&node==0;
    pos(access)=min(P.access_m(access),pos(access)+dt*P.speed_mps(access));
    u=find(edge>0&state==3);e=edge(u);h=reshape(R.depth_m(k,e),[],1);
    wet=1./(1+c.fit.b*h.^c.fit.p);limit=reshape(R.walk_mps(k,e),[],1)/c.reference_mps;
    [~,pos(u)]=agentMove(pos(u),r.length_m(e),P.speed_mps(u).*min(wet,limit),dt);
    u=find((state==3&edge>0)|state==4|state==6);
    [h,v]=agentField(R,k,node(u),edge(u),B.weights);
    inc=agentRisk(h,v,P.priorityClass(u),dt,c);p.risk(u)=p.risk(u)+inc;
end
p.node=node;p.edge=edge;p.pos=pos;p.waiting=waiting;p.state=state;X.people=p;
end
