function A=agentAudit(Z,R,c)
%AGENTAUDIT Independent per-step verification using only archived records.
P=Z.P; N=height(P); dt=Z.step_s; H=Z.history; K=numel(Z.time_s); r=R.roads;
S=R.city.shelters; B=R.city.buildings; M=height(r);
assert(isequal(P.id,(1:N)') && isequal(accumarray(P.buildingID,1),B.persons));
assert(all(P.originNode==B.exitNode(P.buildingID)) && all(P.speed_mps>0));
assert(isequal(Z.time_s,(0:dt:R.time_s(end))') && all(H.state(:,1)==1));
mask=isfinite(P.startTime_s); lag=P.startTime_s-c.alarm_s-P.responseDelay_s;
assert(all(lag(mask)>=0 & lag(mask)<dt+1e-8));
assert(all(sum(Z.counts,2)==N) && all(Z.occupancy<=S.capacity','all'));
assert(all(diff(Z.occupancy,1)>=0,'all') && all(sum(Z.occupancy,2)==Z.counts(:,5)));
E=Z.events; J=Z.entries; changes=0; entries=0; prev=ones(N,1); risk=zeros(N,1); secs=risk;
first=zeros(N,1); cv=0; maxErr=0; waiting=0;
I=sparse([r.fromNode;r.toNode],repmat((1:M)',2,1),1,height(R.city.nodes),M);
means=[R.depth_m*I',R.speed_mps*I']./repmat(full(sum(I,2))',1,2);
for j=1:K
    st=double(H.state(:,j)); n=double(H.node(:,j)); e=double(H.edge(:,j)); x=double(H.position(:,j));
    assert(isequal(accumarray(st,1,[8 1])',Z.counts(j,:)));
    ch=find(prev~=st); ix=changes+(1:numel(ch)); changes=changes+numel(ch);
    assert(isequal(E.id(ix(:)),ch) && isequal(E.from(ix(:)),prev(ch)) && isequal(E.to(ix(:)),st(ch)) && ...
        all(E.time_s(ix)==Z.time_s(j)),'Agent:Log','State/event mismatch at step %d.',j);
    prev=st;
    in=st==5;
    assert(all(n(in)==S.node(P.destinationShelter(in))) && all(e(in)==0) && all(P.arrivalTime_s(in)<=Z.time_s(j)));
    assert(isequal(accumarray(P.destinationShelter(in),ones(nnz(in),1),[height(S),1])',Z.occupancy(j,:)));
    if j==K, break; end
    k=floor(Z.time_s(j)/60)+1; ne=double(H.edge(:,j+1)); nn=double(H.node(:,j+1)); nx=double(H.position(:,j+1));
    on=e>0; access=n==0 & st==3;
    if j==1, entering=find(on); else, entering=find(on & (H.edge(:,j-1)~=e | H.node(:,j-1)~=n)); end
    z=entries+(1:numel(entering)); entries=entries+numel(entering);
    assert(isequal(J.id(z(:)),entering) && isequal(J.edgeID(z(:)),e(entering)) && all(J.time_s(z)==Z.time_s(j)) && ...
        isequal(J.fromNode(z(:)),n(entering)) && isequal(J.toNode(z(:)),r.fromNode(e(entering))+r.toNode(e(entering))-n(entering)));
    assert(all(R.stateCode(k,e(entering))~=4) && all(x(entering)==0));
    assert(all(n(on)==r.fromNode(e(on)) | n(on)==r.toNode(e(on))));
    arrivedOnLink=on & (ne~=e | nn~=n);
    a=find(arrivedOnLink);
    assert(all(nn(a)==r.fromNode(e(a))+r.toNode(e(a))-n(a)) && all(nx(a)==0));
    assert(all(nn(~on & ~access)==n(~on & ~access)) && all(nn(access & nn>0)==P.originNode(access & nn>0)));
    % Final snap to the next vertex is permitted only if the remaining distance fits.
    actual=nx-x; actual(a)=r.length_m(e(a))-x(a);
    b=access & nn>0; actual(b)=P.access_m(b)-x(b);
    expected=zeros(N,1); expected(access)=min(dt*P.speed_mps(access),P.access_m(access)-x(access));
    u=find(on & st==3);
    depth=reshape(R.depth_m(k,e(u)),[],1); f=reshape(R.walk_mps(k,e(u)),[],1)/c.reference_mps;
    expected(u)=min(r.length_m(e(u))-x(u),dt*P.speed_mps(u).*min(f,1./(1+c.fit.b*depth.^c.fit.p)));
    err=max(abs(expected-actual)); maxErr=max(maxErr,err);
    assert(err<=5e-5 && all(actual>=-1e-6),'Agent:Jump','Illegal distance at step %d.',j);
    assert(all(st(on & reshape(R.stateCode(k,max(e,1)),[],1)==4)==6));
    u=find((st==3 & on) | st==4 | st==6); v=e(u); p=n(u);
    d=reshape(R.depth_m(k,max(v,1)),[],1); w=reshape(R.speed_mps(k,max(v,1)),[],1);
    d(v==0)=means(k,p(v==0)); w(v==0)=means(k,p(v==0)+height(R.city.nodes));
    risk(u)=risk(u)+c.riskFactor(P.priorityClass(u)).*(d/c.depthScale_m+w/c.speedScale_mps)*dt/60;
    secs(u)=secs(u)+dt*(d>0 | w>0);
    assert(abs(sum(risk)-Z.totalRisk(j+1))<1e-6);
    step=accumarray(e(entering),ones(numel(entering),1),[M 1])';
    assert(isequal(step,Z.admitted(j,:)) && all(step<=Z.slots(j,:)));
    assert(isequal(Z.request(j,:),step+Z.queue(j,:)));
    waiting=waiting+nnz(st==4); first=first+(st==5); cv=cv+numel(u);
end
assert(all(abs(risk-P.accumulatedRisk)<1e-7 & secs==P.exposureTime_s));
assert(all(P.arrivalTime_s(first>0)==Z.time_s(end)-first(first>0)*dt));
assert(changes==height(E) && entries==height(J) && all(ismember(prev,[5 7 8])));
assert(all(ismember(P.state,["ARRIVED","RESCUED","UNRESOLVED"])));
for k=1:height(R.time_s)-1
    j=(k-1)*60/dt+(1:60/dt);
    assert(isequal(sum(Z.slots(j,:),1),floor(R.capacity_ppm(k,:))));
end
A=table(Z.dynamic,dt,N,K,N*(K-1),maxErr,changes,entries,waiting,cv,...
    'VariableNames',{'dynamic','step_s','N','frames','personSteps','maxError_m','stateChanges','entries','waitingSteps','riskSteps'});
end


