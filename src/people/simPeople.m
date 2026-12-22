function [Z,L]=simPeople(R,P,c,L,dynamic)
%SIMPEOPLE Synchronous admission, motion and event logging. SI units.
% States 1..8 follow config/people.json. Node zero denotes the access link.
online=isfield(L,'opt'); % Optional Phase 8 policy, updated only at minute boundaries.
dt=c.step_s; t=(0:dt:R.time_s(end))'; K=numel(t); N=height(P); ids=P.id;
assert(isequal(ids,(1:N)') && all(diff(R.time_s)==60) && mod(60,dt)==0);
r=R.roads; M=height(r); S=R.city.shelters; H=height(S);
W=sparse([r.fromNode;r.toNode],repmat((1:M)',2,1),1,L.n,M);
weights=full(W)./max(1,full(sum(W,2)));
dest=P.destinationShelter; sink=S.node(dest);
assert(all(accumarray(dest,1,[H 1])<=S.capacity) && all(S.open),'Agent:Reservation','Invalid reservations.');
node=zeros(N,1); edge=node; pos=node; state=ones(N,1); since=inf(N,1);
nextNode=node; waiting=node; start=nan(N,1); arrival=start; exposed=node; risk=node;
lastPlan=ones(N,1); counts=zeros(K,8); occupancy=zeros(K,H); totalRisk=zeros(K,1);
request=zeros(K-1,M); admitted=request; queue=request; slots=request;
events=cell(K,1); changes=events; entries=events;
% Compact snapshots allow an independent full trajectory audit.
history=struct('state',zeros(N,K,'uint8'),'node',zeros(N,K,'uint16'),...
    'edge',zeros(N,K,'uint16'),'position',zeros(N,K,'single'),'queue',zeros(N,K,'uint16'));
for j=1:K
    now=t(j); k=1+floor(now/60); before=state; previousEdge=edge;
    % Commit crossings at the right endpoint, before the next road update.
    accessDone=state==3 & node==0 & pos>=P.access_m;
    node(accessDone)=P.originNode(accessDone); pos(accessDone)=0;
    at=find(edge>0);
    done=at(pos(at)>=r.length_m(edge(at)));
    node(done)=nextNode(done); edge(done)=0; pos(done)=0;
    arrived=node==sink & edge==0 & state~=5 & state~=7;
    state(arrived)=5; arrival(arrived)=now; waiting(arrived)=0;
    if now>=c.alarm_s, state(state==1)=2; end
    ready=state==2 & now>=c.alarm_s+P.responseDelay_s;
    start(ready)=now; state(ready)=3;
    if now==c.rescueTime_s && ~isempty(c.rescueID)
        q=c.rescueID(:);
        assert(all(state(q)==6),'Agent:Rescue','Only a recorded trapped person can be rescued.');
        state(q)=7; waiting(q)=0;
    end
    oldWait=waiting;
    if j<K
        if online && mod(now,60)==0
            backlog=zeros(1,M);
            if j>1, backlog=queue(j-1,:); end
            if L.mode=="mpc"
                % Project unfinished travellers to their next controllable node.
                a=node; lag=zeros(N,1); access=a==0; moving=edge>0;
                a(access)=P.originNode(access); a(moving)=nextNode(moving);
                lag(access)=max(0,c.alarm_s+P.responseDelay_s(access)-now)+...
                    max(0,P.access_m(access)-pos(access))./P.speed_mps(access);
                vel=reshape(R.walk_mps(k,edge(moving)),[],1).*P.speed_mps(moving)/c.reference_mps;
                lag(moving)=(r.length_m(edge(moving))-pos(moving))./max(eps,vel);
                active=state~=5 & state~=7;
                index=a(active)+L.n*(dest(active)-1);
                L.demand=accumarray(index,ones(nnz(active),1),[L.n*H 1]);
                L.lag=accumarray(index,min(L.opt.ctrl.penalty_s,lag(active)),[L.n*H 1])./max(1,L.demand);
                L.present=freq(dest(state==5),H)';
            end
            L=routeUpdate(L,R,c,k,backlog);
        end
        % Incumbents on newly closed roads stop at their exact position.
        on=find(edge>0 & state~=7); state(on)=3;
        state(on(R.stateCode(k,edge(on))==4))=6;
        at=find(node>0 & edge==0 & state~=5 & state~=7);
        key=node(at)+L.n*(dest(at)-1); old=lastPlan(at);
        plan=1+dynamic*(k-1);
        chosen=L.edge(key,plan);
        prior=L.edge(sub2ind(size(L.edge),key,old));
        change=chosen~=prior;
        if any(change)
            z=at(change);
            changes{j}=[now+zeros(size(z)),z,node(z),old(change),plan+zeros(size(z)),prior(change),chosen(change)];
        end
        lastPlan(at)=plan;
        waiting(at)=chosen; nextNode(at)=L.next(key,plan);
        since(at(oldWait(at)~=chosen | isinf(since(at))))=now;
        state(at)=4;
        blocked=chosen==0 | reshape(R.stateCode(k,max(1,chosen)),[],1)==4;
        state(at(blocked))=6;
        cap=agentSlots(R.capacity_ppm(k,:),dt,mod(now,60));
        gate=agentQueue(waiting,since,P.tie,cap);
        assert(~any(state(gate)==6),'Agent:Closed','Closed edge admitted a person.');
        ne=waiting(gate);
        request(j,:)=freq(waiting,M); admitted(j,:)=freq(ne,M); slots(j,:)=cap;
        edge(gate)=ne; waiting(gate)=0; since(gate)=inf; state(gate)=3;
        queue(j,:)=freq(waiting,M);
        if any(gate)
            entries{j}=[now+zeros(size(ne)),ids(gate),node(gate),ne,nextNode(gate),lastPlan(gate)];
        end
    else
        state(state~=5 & state~=7)=8;
    end
    changed=find(state~=before);
    if ~isempty(changed)
        e=max(edge,waiting); z=e==0; e(z)=previousEdge(z);
        e(state==6 & edge==0 & waiting==0)=0;
        if j==K, e=max(e,oldWait); end
        events{j}=[now+zeros(size(changed)),changed,before(changed),state(changed),...
            node(changed),e(changed),dest(changed)];
    end
    counts(j,:)=accumarray(state,1,[8 1])'; occupancy(j,:)=freq(dest(state==5),H);
    totalRisk(j)=sum(risk);
    assert(sum(counts(j,:))==N && all(occupancy(j,:)'<=S.capacity),'Agent:Mass','Population error.');
    history.state(:,j)=state; history.edge(:,j)=edge; history.node(:,j)=node;
    history.position(:,j)=pos; history.queue(:,j)=waiting;
    if j==K, break; end
    % Access and road travel cannot consume the same time interval.
    access=state==3 & node==0;
    pos(access)=min(P.access_m(access),pos(access)+dt*P.speed_mps(access));
    u=find(edge>0 & state==3); e=edge(u);
    h=reshape(R.depth_m(k,e),[],1);
    wet=1./(1+c.fit.b*h.^c.fit.p);
    limit=reshape(R.walk_mps(k,e),[],1)/c.reference_mps;
    speed=P.speed_mps(u).*min(wet,limit);
    [~,pos(u)]=agentMove(pos(u),r.length_m(e),speed,dt);
    % On an edge use its measurements. At nodes use the incident-link mean,
    % even when every route is unavailable. Do not erase disconnected exposure.
    u=find((state==3 & edge>0) | state==4 | state==6);
    [h,v]=agentField(R,k,node(u),edge(u),weights);
    [inc,secs]=agentRisk(h,v,P.priorityClass(u),dt,c);
    risk(u)=risk(u)+inc; exposed(u)=exposed(u)+secs;
end
E=asTable(events,{'time_s','id','from','to','node','edgeID','shelterID'});
causes=["initial","alarm","movement","queue","admission","blocked","rescue","horizon"];
E.reason=causes(E.to)'; E.reason(E.to==3 & E.from==2)="response";
E.reason(E.to==3 & E.from==6)="resumed";
E.reason(E.to==6 & E.edgeID==0)="no_path";
B=asTable(entries,{'time_s','id','fromNode','edgeID','toNode','planID'});
C=asTable(changes,{'time_s','id','node','oldPlan','newPlan','oldEdge','newEdge'});
C.reason=repmat("cost",height(C),1);
if ~isempty(C)
    closed=R.stateCode(sub2ind(size(R.stateCode),C.newPlan,max(1,C.oldEdge)))==4;
    C.reason(closed)="closure"; C.reason(C.oldEdge==0)="reconnected"; C.reason(C.newEdge==0)="no_path";
        key=C.node+L.n*(dest(C.id)-1);
    previous=sub2ind(size(L.edge),key,C.oldPlan);
    current=sub2ind(size(L.edge),key,C.newPlan);
    C.oldCost_s=L.cost(previous); C.newCost_s=L.cost(current);
    C.sharedSolve_ms=1000*L.elapsed_s(C.newPlan);
else
    C.oldCost_s=zeros(0,1); C.newCost_s=zeros(0,1); C.sharedSolve_ms=zeros(0,1);
end
P.currentNode=node; P.state=string(c.states(state)); P.startTime_s=start;
P.arrivalTime_s=arrival; P.accumulatedRisk=risk; P.exposureTime_s=exposed;
P.lastUpdateTime_s=repmat(t(end),N,1); P.routeIndex=ones(N,1); P.route=cell(N,1);
for i=1:N, P.route{i}=P.originNode(i); end
for i=1:height(B)
    a=B.id(i); P.route{a}(end+1)=B.toNode(i); P.routeIndex(a)=P.routeIndex(a)+1;
end
P.routeIndex=P.routeIndex-(edge>0);
Z=struct('dynamic',dynamic,'step_s',dt,'time_s',t,'counts',counts,'occupancy',occupancy,...
    'totalRisk',totalRisk,'P',P,'events',E,'changes',C,'entries',B,'history',history,...
    'request',request,'admitted',admitted,'slots',slots,'queue',queue);
end
function y=freq(v,m)
v=v(v>0); y=accumarray(v(:),ones(numel(v),1),[m 1])';
end
function T=asTable(chunks,names)
a=vertcat(chunks{:});
if isempty(a), a=zeros(0,numel(names)); end
T=array2table(a,'VariableNames',names);
end



