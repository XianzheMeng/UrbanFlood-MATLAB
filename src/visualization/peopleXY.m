function [x,y]=peopleXY(D,R,i)
%PEOPLEXY Reconstruct positions on the source connector or a directed edge.
b=R.city.buildings; V=R.city.nodes; r=R.roads; P=D.P; H=D.history;
n=double(H.node(i,:))'; e=double(H.edge(i,:))'; a=double(H.position(i,:))';
x=V.x_m(max(n,1)); y=V.y_m(max(n,1));
access=n==0; j=P.buildingID(i); u=P.originNode(i);
dx=V.x_m(u)-b.x_m(j); dy=V.y_m(u)-b.y_m(j);
x(access)=b.x_m(j)+sign(dx)*min(abs(dx),a(access));
y(access)=b.y_m(j)+sign(dy)*max(0,a(access)-abs(dx));
m=e>0; next=r.fromNode(e(m))+r.toNode(e(m))-n(m);
f=a(m)./r.length_m(e(m));
x(m)=x(m)+f.*(V.x_m(next)-x(m));y(m)=y(m)+f.*(V.y_m(next)-y(m));
end
