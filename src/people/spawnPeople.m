function P=spawnPeople(R,c)
%SPAWNPEOPLE Anonymous individuals, fixed shelter reservations, private RNG.
B=R.city.buildings; X=R.city.service.assignment;
[bi,si,n]=find(X); N=sum(n); id=(1:N)';
buildingID=repelem(bi,n); destinationShelter=repelem(si,n);
originNode=B.exitNode(buildingID);
stream=RandStream('mt19937ar','Seed',c.seed);
priorityClass=1+(rand(stream,N,1)<c.priorityShare);
speed_mps=c.reference_mps*c.speedFactor(priorityClass).* ...
    (1+c.speedNoise*(2*rand(stream,N,1)-1));
responseDelay_s=c.delayMedian_s*c.delayFactor(priorityClass).*exp(c.delayLogSigma*randn(stream,N,1));
access_m=B.access_m(buildingID);
tie=rand(stream,N,1);
P=table(id,buildingID,originNode,destinationShelter,speed_mps,responseDelay_s,priorityClass,access_m,tie);
assert(all(speed_mps>0 & responseDelay_s>=0));
end
