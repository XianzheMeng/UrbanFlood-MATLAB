function p=rainProfile(rows)
%RAINPROFILE Editor contract: [start_min,end_min,left_mmph,right_mmph].
% Discontinuous intensities are allowed. Encode dry intervals explicitly.
% Output p is a validated struct in seconds and mm/h. No time extrapolation.
if istable(rows)
    cols={'start_min','end_min','left_mmph','right_mmph'};
    assert(all(ismember(cols,rows.Properties.VariableNames)),'Rain:Schema','Wrong column names.');
    rows=rows{:,cols};
end
assert(isnumeric(rows) && isreal(rows) && ismatrix(rows) && size(rows,2)==4 && ...
    ~isempty(rows) && all(isfinite(rows) & rows>=0,'all'),'Rain:Values','Expected finite nonnegative Nx4.');
rows=double(rows);
assert(all(rows(:,2)>rows(:,1)) && all(rows(2:end,1)==rows(1:end-1,2)),...
    'Rain:Time','Intervals must be ordered, contiguous and of positive duration.');
p.a=60*rows(:,1); p.b=60*rows(:,2);
p.left=rows(:,3); p.right=rows(:,4);
p.slope=(p.right-p.left)./(p.b-p.a);
p.peak_mmph=max([p.left;p.right]);
p.peak_s=unique([p.a(p.left==p.peak_mmph);p.b(p.right==p.peak_mmph & p.left~=p.right)]);
p.total_mm=sum((p.b-p.a).*(p.left+p.right)/7200);
end
