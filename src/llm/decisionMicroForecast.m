function forecast=decisionMicroForecast(D,k)
%DECISIONMICROFORECAST Freeze all road fields and the current tree for 10 min.
% Select time-invariant agent covariates only. Assert the observed prefix.
P=D.Z.P(:,{'id','destinationShelter','access_m','originNode','responseDelay_s','speed_mps','tie','priorityClass'});
R=D.R;R.time_s=(0:60:(k+9)*60)';
for field=["depth_m","speed_mps","stateCode","walk_mps","capacity_ppm"]
    x=R.(field);R.(field)=x([1:k repmat(k,1,10)],:);
end
L=struct('n',D.L.n);
for field=["next","edge","cost"]
    x=D.L.(field);L.(field)=x(:,[1:k repmat(k,1,10)]);
end
L.elapsed_s=zeros(k+10,1);
Z=simPeople(R,P,D.c,L,true);j=1+(k-1)*6;
for key=["node","edge","position","state","queue"]
    assert(isequal(Z.history.(key)(:,1:j),D.Z.history.(key)(:,1:j)));
end
forecast=Z.counts(end,5)-Z.counts(j,5); 
end

