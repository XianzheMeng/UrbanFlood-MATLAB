function Q=routeProof(R,L)
%ROUTEPROOF Verify both searches against MATLAB graph for all node-shelter pairs.
n=L.n; m=height(R.city.shelters);
a=zeros((numel(R.time_s)-1)*n*m,8); z=0;
for k=1:numel(R.time_s)-1
    w=L.weight(:,k); good=isfinite(w);
    G=graph(L.ends(good,1),L.ends(good,2),w(good),n);
    oracle=distances(G,1:n,R.city.shelters.node);
    for i=1:n
        for j=1:m
            b=R.city.shelters.node(j);
            x=routeSearch(L.xy,L.ends,w,i,b,"astar");
            y=routeSearch(L.xy,L.ends,w,i,b,"dijkstra");
            ref=oracle(i,j); er=0;
            if isfinite(ref)
                er=max(abs([x.cost y.cost L.cost(i+(j-1)*n,k)]-ref));
                for path={x,y}
                    p=path{1}; u=p.nodes; e=p.edges;
                    assert(u(1)==i && u(end)==b && numel(u)==numel(e)+1);
                    if ~isempty(e)
                        assert(isequal(sort([u(1:end-1)' u(2:end)'],2),sort(L.ends(e,:),2)) && ...
                            all(isfinite(w(e))) && abs(sum(w(e))-ref)<1e-6);
                    end
                end
            else
                assert(isinf(x.cost) && isinf(y.cost) && isinf(L.cost(i+(j-1)*n,k)));
            end
            assert(er<1e-6,'Route:Cost','Unexpected shortest-path cost.');
            z=z+1;a(z,:)=[k i b ref er x.expanded y.expanded isfinite(ref)];
        end
    end
end
Q=array2table(a,'VariableNames',{'frame','origin','sink','best_s','error_s','aStarExpanded','dijkstraExpanded','reachable'});
end

