function [rate_mmph,depth_mm]=rainAt(p,time_s)
%RAINAT Right-continuous rate and analytical cumulative rainfall from t=0.
% Negative times are dry. Upper endpoints receive the new segment's rate.
validateattributes(time_s,{'numeric'},{'real','finite'});
t=double(time_s);
rate_mmph=zeros(size(t)); depth_mm=rate_mmph;
for k=1:numel(p.a)
    u=min(max(t-p.a(k),0),p.b(k)-p.a(k));
    depth_mm=depth_mm+u.*(p.left(k)+0.5*p.slope(k)*u)/3600;
    active=t>=p.a(k) & t<p.b(k);
    rate_mmph(active)=p.left(k)+p.slope(k)*u(active);
end
end
