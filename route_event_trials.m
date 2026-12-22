function T=route_event_trials(src)
%ROUTE_EVENT_TRIALS Separate counterfactual dispatches from a common snapshot.
root=fileparts(mfilename('fullpath'));oldPath=path;reset=onCleanup(@()path(oldPath));
addpath(fullfile(root,'src','evacuation'),fullfile(root,'src','people'),fullfile(root,'src','hydrology'));
[R,c,o]=routeInputs(root);A=load(fullfile(src,'route.mat')); Z=A.Z; L=A.L;
assert(isequaln(o,A.o));k=29;j=(k-1)*60/c.step_s+1;
% Read pre-decision positions at t=1680 using the previous substep.
% Derive the next node of an incumbent from its entry, without a future lookup.
ids=find(Z.history.state(:,j-1)~=5);node=double(Z.history.node(ids,j-1));e=double(Z.history.edge(ids,j-1));
node(node==0)=Z.P.originNode(ids(node==0));road=e>0;
node(road)=sum(L.ends(e(road),:),2)-node(road);
old=Z.P.destinationShelter(ids);
W=routeForecast(R,c,o,k,Z.queue(j-1,:));w0=W.safe+W.wait;
S0=R.city.shelters;S0.occupied=Z.occupancy(j-1,:)';
assert(numel(ids)+sum(S0.occupied)==height(Z.P));
T=table;plans=struct;
% Control is also solved from scratch to isolate the effect of each shock.
for h=0:7
    f=false(1,9);f(max(1,h))=true;S=S0;w=w0;n=node;prev=old;id=ids;
    switch h
        case 0, f(:)=false;f(9)=true;
        case 1, w(29)=Inf;                      % unexpected closure
        case 2, w(25)=w(25)*2;                % risk surcharge
        case 3, S.occupied(3)=S.capacity(3);   % external occupants
        case 4, S.open(3)=false;              % existing occupants stay
        case 5, w(W.forbid)=Inf;              % scheduler receives revised exclusion mask
        case 6
            n=[node;12*ones(100,1)];prev=[old;zeros(100,1)];id=[ids;height(Z.P)+(1:100)'];
        case 7
            q=find(ids==o.testCaseID);assert(isscalar(q) && ~road(q) && node(q)==12);n(q)=7;
    end
    [d,m]=redispatch(L,n,prev,S,w,f);
    label=m.label;if h==0,label="control";control=d;end
    d.id=id;changed=d.newDest(1:numel(ids))~=control.newDest;
    next=d.edge(1:numel(ids))~=control.edge;
    assert(m.trigger && abs(m.gap)<1e-6 && ~any(d.edge>0 & isinf(w(max(d.edge,1)))));
    if h==3 || h==4,assert(~any(d.newDest==3));end
    if h==1,assert(~any(d.edge==29));end
    if h==6,assert(height(d)==height(control)+100);end
    plans.(label)=struct('D',d,'S',S,'w',w,'m',m);
    row=table(h,label,height(d),nnz(changed),nnz(next),m.unserved,m.gap,1000*m.seconds,...
        'VariableNames',{'planID','event','pending','destDiffVs0','edgeDiffVs0','unserved','gap','solve_ms'});
    T=[T;row]; %#ok<AGROW>
end
[d,m]=redispatch(L,node,old,S0,w0,false(1,9));assert(~m.trigger && isequal(d.newDest,old));
save(fullfile(src,'event_plans.mat'),'plans','k','j','-v7');
writetable(T,fullfile(src,'event_trials.csv'));
end
