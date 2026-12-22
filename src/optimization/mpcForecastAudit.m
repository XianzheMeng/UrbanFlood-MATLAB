function [T,H,paths]=mpcForecastAudit(R,c,o,Z,L)
%MPCFORECASTAUDIT Post-run comparison. Full windows only, no future in decisions.
D=L.mpc;K=numel(D.pick);a=o.ctrl;span=a.horizon_min;N=height(Z.P);
k=(1:K)';tick=(k-1)*60/c.step_s+1;ix=sub2ind(size(D.valid),k,D.pick);
pred=D.metrics(:,:,1);pred=pred(ix)*N/60;
actual=nan(K,1);arrivals=actual; rain=actual;depth=actual;closed=actual;
for i=1:K-span+1
    last=tick(i)+span*60/c.step_s;
    actual(i)=sum(N-Z.counts(tick(i):last-1,5))*c.step_s/60;
    arrivals(i)=Z.counts(last,5)-Z.counts(tick(i),5);
    rain(i)=L.rain(i+span);depth(i)=mean(R.depth_m(i+span,:));
    closed(i)=nnz(R.stateCode(i+span,:)==4);
end
T=table(k,k-1,D.selected,D.score,pred,actual,pred-actual,D.arrivals(ix),arrivals,...
    D.rain(:,end),rain,D.depth(:,end),depth,D.closed(:,end),closed,1000*L.elapsed_s(k),...
    'VariableNames',{'frame','start_min','choice','score','forecast_person_min','actual_person_min',...
    'error_person_min','forecast_arrivals','actual_arrivals','forecast_mmph','rain_mmph',...
    'forecast_m','depth_m','forecast_closed','closed','solver_ms'});
H=table;
for j=1:numel(D.names)
    M=reshape(D.metrics(:,j,:),K,[]);
    H=[H;[table(k,repmat(D.names(j),K,1),D.valid(:,j),D.reason(:,j),D.objective(:,j),D.pick==j,...
        'VariableNames',{'frame','name','valid','reason','score','executed'}),...
        array2table(M,'VariableNames',{'area_s','mean_s','p95_s','risk_s','metres','loadSD','change','queue_s'})]]; %#ok<AGROW>
end
H=sortrows(H,'frame');assert(all(H.valid(H.executed)) && nnz(H.executed)==K);
% Compare policies at the same measured backlog, origin and destination.
i=o.testCaseID;frame=29;u=Z.P.originNode(i);s=Z.P.destinationShelter(i);goal=R.city.shelters.node(s);
W=routeForecast(R,c,o,frame,Z.queue(tick(frame)-1,:));paths=table;
for j=[1 2 D.pick(frame)]
    x=u;edges=[];
    while x(end)~=goal
        r=x(end)+L.n*(s-1);
        edge=double(D.candidateEdge(r,j,frame));assert(edge>0 && numel(edges)<L.n);
        edges(end+1)=edge;x(end+1)=double(D.candidateNext(r,j,frame)); %#ok<AGROW>
    end
    paths=[paths;table(frame,i,D.names(j),string(mat2str(x)),string(mat2str(edges)),sum(L.length(edges)),...
        sum(W.travel(edges))/60,sum(W.wait(edges))/60,sum(W.risk(edges)),D.valid(frame,j),...
        'VariableNames',{'frame','id','tree','nodes','edges','length_m','walk_min','wait_min','risk_s','valid'})]; %#ok<AGROW>
end
paths.arm=["static";"risk";"mpc"];
end
