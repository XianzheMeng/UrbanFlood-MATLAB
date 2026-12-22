function T=routeExample(R,P,c,o,Z,L)
%ROUTEEXAMPLE Freeze a single queue, node and destination from the original case.
i=o.testCaseID; first=find(Z.entries.id==i,1); a=P.originNode(i);
assert(Z.entries.fromNode(first)==a);
b=R.city.shelters.node(P.destinationShelter(i)); stamp=Z.entries.time_s(first);
k=floor(stamp/60)+1; backlog=Z.queue((k-1)*60/c.step_s,:);
W=routeForecast(R,c,o,k,backlog); T=table;
for mode=["static","risk","window","progressive"]
    w=W.travel;
    if mode=="static"
        w=R.roads.length_m/c.reference_mps; w(W.closed)=Inf;
    elseif mode=="risk", w=W.safe;
    elseif mode=="window", w=W.total;
    else, w=W.safe+o.queueWeight*W.wait;w(W.strict)=Inf;
    end
    q=routeSearch(L.xy,L.ends,w,a,b,"astar"); d=routeSearch(L.xy,L.ends,w,a,b,"dijkstra");
    assert(isequal(q.cost,d.cost) || abs(q.cost-d.cost)<1e-7);
    e=q.edges; risk=sum(W.risk(e)); travel=sum(W.travel(e)); wait=sum(W.wait(e));
    len=sum(R.roads.length_m(e));
    if isempty(e) && a~=b,risk=NaN;travel=Inf;wait=NaN;len=NaN;end
    x=table(mode,i,stamp,a,b,string(mat2str(q.nodes)),string(mat2str(e)),len,travel,wait,risk,q.cost,...
        q.reason,d.expanded,q.expanded,'VariableNames',{'policy','id','time_s','source','sink','nodes','edges',...
        'length_m','travel_s','queue_s','risk_s','objective_s','status','Dijkstra','Astar'});
    T=[T;x]; %#ok<AGROW>
end
end
