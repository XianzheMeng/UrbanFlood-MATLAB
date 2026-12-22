function L=agentPolicy(R,c)
%AGENTPOLICY One current-snapshot shortest-path tree per open shelter.
% Row = node + (shelter ID - 1)*node count. Values are original road IDs.
r=R.roads; n=height(R.city.nodes); S=R.city.shelters; m=height(S);
nt=numel(R.time_s); edge=zeros(n*m,nt); goal=edge; cost=inf(n*m,nt);
sec=zeros(nt,1); prev=zeros(height(r),1);
for k=1:nt
    clock=tic;
    % Separate behavioral speed and road controls: the smaller speed binds.
    v=min(R.walk_mps(k,:)',c.reference_mps./(1+c.fit.b*R.depth_m(k,:)'.^c.fit.p));
    hazard=R.depth_m(k,:)'/c.depthScale_m+R.speed_mps(k,:)'/c.speedScale_mps;
    weight=inf(height(r),1); ok=v>0 & R.stateCode(k,:)'~=4;
    weight(ok)=r.length_m(ok)./v(ok).*(1+c.riskWeight*hazard(ok));
    if k==1, weight=r.length_m/c.reference_mps; end
    if isequal(weight,prev) && k>1
        edge(:,k)=edge(:,k-1); goal(:,k)=goal(:,k-1); cost(:,k)=cost(:,k-1);
    else
        good=isfinite(weight); G=graph(r.fromNode(good),r.toNode(good),weight(good),n);
        D=distances(G,1:n,S.node);
        % Min over neighbors; equal costs resolve to the lowest edge ID.
        for s=1:m
            if ~S.open(s), continue; end
            for i=1:n
                z=i+n*(s-1); cost(z,k)=D(i,s);
                if i==S.node(s) || ~isfinite(D(i,s)), continue; end
                e=find(good & (r.fromNode==i | r.toNode==i));
                u=r.fromNode(e)+r.toNode(e)-i;
                [best,j]=min(weight(e)+D(u,s));
                assert(abs(best-D(i,s))<1e-6 && D(u(j),s)<D(i,s),'Agent:Tree','Invalid branch.');
                edge(z,k)=e(j);goal(z,k)=u(j);
            end
        end
    end
    sec(k)=toc(clock); prev=weight;
end
L=struct('edge',edge,'next',goal,'cost',cost,'elapsed_s',sec,'n',n);
end
