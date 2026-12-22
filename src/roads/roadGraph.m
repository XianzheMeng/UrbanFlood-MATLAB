function G=roadGraph(R,k,mode)
%ROADGRAPH Undirected snapshot. Closed edges are absent, even at isolated nodes.
arguments
    R struct
    k (1,1) double {mustBeInteger,mustBePositive}
    mode (1,1) string {mustBeMember(mode,["walk","car"])} = "walk"
end
if mode=="walk", time=R.travel_s(k,:)'; else, time=R.carTravel_s(k,:)'; end
use=R.stateCode(k,:)'~=4 & isfinite(time) & time>0;
r=R.roads(use,:);
edges=table([r.fromNode r.toNode],time(use),r.edgeID,'VariableNames',{'EndNodes','Weight','edgeID'});
G=graph(edges,R.city.nodes);
end

