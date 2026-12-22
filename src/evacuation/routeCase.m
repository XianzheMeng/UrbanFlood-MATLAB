function [Z,L,s]=routeCase(R,P,c,o,mode,method)
%ROUTECASE Execute through the same movement engine for every routing rule.
[P,~,info]=routeReserve(R,P,method);
assert(~any(info.overflow) && ~any(info.missing),'Route:Beds','No feasible full allocation.');
L=routeInit(R,o,mode); [Z,L]=simPeople(R,P,c,L,true);
s=agentStats(Z,c);s.policy=mode;s.assignment=method;
end
