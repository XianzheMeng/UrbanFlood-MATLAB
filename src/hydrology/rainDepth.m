function depth_mm=rainDepth(p,start_s,end_s)
%RAINDEPTH Integrate arbitrary scalar or paired step bounds in seconds.
% Integrate each intersected piece using its own one-sided endpoints.
validateattributes(start_s,{'double'},{'finite','real'});
validateattributes(end_s,{'double'},{'finite','real'});
assert(isequal(size(start_s),size(end_s)) && all(end_s>=start_s,'all'),...
    'Rain:Bounds','Step bounds must have equal sizes and be ordered.');
depth_mm=zeros(size(start_s));
for j=1:numel(p.a)
    lo=max(start_s,p.a(j)); hi=min(end_s,p.b(j));
    width=max(0,hi-lo);
    depth_mm=depth_mm+width.*(p.left(j)+p.slope(j)*((lo+hi)/2-p.a(j)))/3600;
end
end
