function M=decisionSolve(D,pct)
%DECISIONSOLVE Rebuild all five candidates on a clean optimization record.
% Use the PRE-admission queue. The current minute's queue is an outcome.
k=D.k;R=D.R;R.capacity_ppm(k,:)=R.capacity_ppm(k,:)*(pct/100);
old=D.L.mpc;L=routeInit(R,D.o,"mpc");L.rain=D.L.rain;
L.demand=old.mass(:,k);L.lag=old.delay(:,k);L.present=old.occupied(:,k);
q=zeros(1,height(R.roads));
if k>1,L.edge(:,k-1)=D.L.edge(:,k-1);q=D.Z.queue(D.j-1,:);end
L=routeUpdate(L,R,D.c,k,q);M=L.mpc;
end
