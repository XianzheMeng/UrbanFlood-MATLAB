function [h,v]=agentField(R,k,node,edge,weights)
%AGENTFIELD Assign edge exposure or incident-edge arithmetic mean at a node.
h=zeros(size(edge)); v=h; a=edge>0;
h(a)=R.depth_m(k,edge(a)); v(a)=R.speed_mps(k,edge(a));
if any(~a)
    hu=weights*R.depth_m(k,:)'; vu=weights*R.speed_mps(k,:)';
    h(~a)=hu(node(~a)); v(~a)=vu(node(~a));
end
end
