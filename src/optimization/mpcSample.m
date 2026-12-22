function z=mpcSample(Z,R)
%MPCSAMPLE Individual observations including unfinished paths, metres and seconds.
P=Z.P;J=Z.entries;N=height(P);
metres=accumarray(J.id,R.roads.length_m(J.edgeID),[N 1]);
e=double(Z.history.edge(:,end)); i=e>0;
metres(i)=metres(i)-R.roads.length_m(e(i))+double(Z.history.position(i,end));
assert(all(metres>=-1e-7) && all(sum(Z.counts,2)==N) && all(Z.admitted<=Z.slots,'all'));
assert(all(Z.occupancy<=R.city.shelters.capacity','all') && all(sum(Z.occupancy,2)==Z.counts(:,5)));
assert(all(R.stateCode(sub2ind(size(R.stateCode),1+floor(J.time_s/60),J.edgeID))~=4));
z=struct('arrival_s',P.arrivalTime_s,'risk',P.accumulatedRisk,'occupancy',Z.occupancy,...
    'counts',Z.counts,'metres',metres,'changes',height(Z.changes),'dest',P.destinationShelter);
end
