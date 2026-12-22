function [P,X,info]=routeReserve(R,P,method)
%ROUTERESERVE Allocate only available beds, retain the original person IDs.
S=R.city.shelters; B=R.city.buildings;
free=(S.capacity-S.occupied).*double(S.open & S.safety~="UNSAFE");
D=R.city.distance_m; D(:,~S.open | S.safety=="UNSAFE")=Inf;
if method=="prior"
    X=R.city.service.assignment;
    info=struct('sum_m',sum(X(X>0).*D(X>0)),'missing',B.persons-sum(X,2),...
        'overflow',max(0,sum(X,1)'-free),'dualGap',NaN);
    return
end
[X,info]=beds(D,B.persons,free,method);
P.destinationShelter(:)=0;
for i=1:height(B)
    ids=find(P.buildingID==i);
    assigned=repelem((1:height(S))',X(i,:)');
    P.destinationShelter(ids(1:numel(assigned)))=assigned;
end
end
