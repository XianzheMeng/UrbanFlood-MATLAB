function L=routeInit(R,o,mode)
%ROUTEINIT Allocate policy storage. Each column is filled on its own clock tick.
L.n=height(R.city.nodes); m=height(R.roads); n=numel(R.time_s);
L.ends=R.roads{:,{'fromNode','toNode'}}; L.xy=R.city.nodes{:,{'x_m','y_m'}};
L.length=R.roads.length_m; L.mode=mode; L.opt=o;
L.edge=zeros(L.n*height(R.city.shelters),n);L.next=L.edge;L.cost=inf(size(L.edge));
L.weight=inf(m,n); L.limit=L.weight;L.wait=zeros(m,n);L.block=false(m,n);L.elapsed_s=zeros(n,1);
if mode=="mpc", L=initMPC(L,R); end
end



