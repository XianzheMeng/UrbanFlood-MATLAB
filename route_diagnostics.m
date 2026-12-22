function [E,H,S]=route_diagnostics(src)
%ROUTE_DIAGNOSTICS Audit decision quality against later simulated observations.
% Future values are accessed here only, after the entire trajectory is frozen.
root=fileparts(mfilename('fullpath'));old=path;reset=onCleanup(@()path(old));
addpath(fullfile(root,'src','evacuation'),fullfile(root,'src','people'),fullfile(root,'src','hydrology'));
[R,c,o]=routeInputs(root);a=load(fullfile(src,'route.mat')); Z=a.Z; L=a.L;
assert(isequaln(o,a.o)); n=numel(R.time_s)-1; span=o.forecast_s/60;
assert(span==fix(span) && span>0);
H=zeros(n,6); edgeRows=cell(n,1);sinks=R.city.shelters.node(Z.P.destinationShelter);
for k=1:n
    open=R.stateCode(k,:)~=4;g=graph(L.ends(open,1),L.ends(open,2),ones(1,nnz(open)),L.n);
    group=conncomp(g); cnt=zeros(1,3);
    for j=1+(k-1)*60/c.step_s:k*60/c.step_s
        at=Z.history.state(:,j)==6;
        stopped=at & Z.history.edge(:,j)>0; nodes=find(at & ~stopped);
        x=double(Z.history.node(nodes,j)); assert(all(x>0));
        cut=group(x)~=group(sinks(nodes)); key=x+L.n*(Z.P.destinationShelter(nodes)-1);
        assert(all(isinf(L.cost(key,k))));
        cnt=cnt+[nnz(stopped),nnz(cut),nnz(~cut)];
        assert(nnz(at)==Z.counts(j,6));
    end
    H(k,:)=[k R.time_s(k) cnt*c.step_s/60 sum(cnt)*c.step_s/60];
    if k+span>n+1,continue;end
    e=find(open)'; future=R.stateCode(k+(1:span),e)==4;
    [actual,ix]=max(future,[],1);actual=logical(actual(:));obs=ix(:)*60;obs(~actual)=Inf;
    pred=L.limit(e,k); estimate=isfinite(pred);
    edgeRows{k}=table(k+zeros(size(e)),e,pred,obs,estimate,actual,...
        'VariableNames',{'frame','edge','prediction_s','realized_s','forecast','closure'});
end
E=vertcat(edgeRows{1:n+1-span});
H=array2table(H,'VariableNames',{'frame','time_s','onEdge_min','cut_min','forecast_min','total_min'});
assert(abs(sum(H.total_min)-sum(Z.counts(:,6))*c.step_s/60)<1e-8);
tp=nnz(E.forecast & E.closure);fp=nnz(E.forecast & ~E.closure);
fn=nnz(~E.forecast & E.closure);tn=nnz(~E.forecast & ~E.closure);
S=table(tp,fp,fn,tn,tp/(tp+fp),tp/(tp+fn),...
    'VariableNames',{'TP','FP','FN','TN','precision','recall'});
writetable(E,fullfile(src,'forecast_check.csv'));writetable(H,fullfile(src,'blocked_minutes.csv'));
writetable(S,fullfile(src,'forecast_scores.csv'));
end
