function [flags,why]=routeTriggers(events)
%ROUTETRIGGERS Combine simultaneous updates without dropping trigger reasons.
labels=["closure","upgrade","full","shelter_closed","rain_update","demand","deviation","forecast","queue"];
assert(islogical(events) && size(events,2)==numel(labels),'Route:Events','Expected 9 event flags.');
flags=any(events,2);why=repmat("clock",size(flags));
for k=find(flags)'
    why(k)=join(labels(events(k,:)),"+");
end
end
