function label=decisionClaim(q,records,cfg)
%DECISIONCLAIM Resolve one typed assertion against a session-local log.
% Missing, stale or ambiguous references never enter the match denominator.
label="NO_EVIDENCE";
required=["request","version","kind","field","unit","value"];
if ~isstruct(q)||~isscalar(q)||~all(isfield(q,required))||~isnumeric(q.value)||...
        ~isreal(q.value)||~isscalar(q.value)||~isfinite(q.value),return;end
for key=required(1:5)
    a=q.(key);if ~(ischar(a)&&isrow(a)||isstring(a)&&isscalar(a)&&~ismissing(a)),return;end
end
idx=find(string({records.request})==string(q.request));
if ~isscalar(idx),return;end
r=records(idx);key=string(q.field);
if string(r.code)~="OK"||string(q.version)~=string(r.version)||~isfield(r.data,key),return;end
v=r.data.(key);if ~isnumeric(v)||~isscalar(v)||~isfinite(v),return;end
S=decisionSchema;s=S([S.name]==string(r.tool));label="MISMATCH";
if string(q.unit)~=s.output.(key)||string(q.kind)~=string(r.kind),return;end
tol=cfg.absoluteTolerance+cfg.relativeTolerance*abs(v);
if any(string(q.unit)==["person","plan","road","id","building","min","%"]),tol=0;end
if abs(double(q.value)-double(v))<=tol,label="MATCH";end
end
