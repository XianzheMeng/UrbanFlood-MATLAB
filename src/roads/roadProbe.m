function P=roadProbe(t,cap,arrivals)
%ROADPROBE Isolated edge load test. Each row is a half-open time interval.
% cap in persons/min, arrivals in whole persons. No fractional service carryover.
dt=diff(t(:))/60;
assert(isequal(size(cap),size(arrivals)) && numel(dt)==size(cap,1) && all(dt>0) && ...
    all(isfinite(cap) & cap>=0,'all') && all(isfinite(arrivals) & arrivals>=0 & arrivals==fix(arrivals),'all'));
slots=floor(cap.*dt); demand=zeros(size(slots)); served=demand; queue=demand;
q=zeros(1,size(slots,2));
for k=1:numel(dt)
    demand(k,:)=q+arrivals(k,:);
    served(k,:)=min(demand(k,:),slots(k,:));
    q=demand(k,:)-served(k,:); queue(k,:)=q;
end
ratio=nan(size(slots)); ok=slots>0; ratio(ok)=demand(ok)./slots(ok);
P=struct('slots',slots,'arrivals',arrivals,'demand',demand,'served',served,'queue',queue,'ratio',ratio);
end
