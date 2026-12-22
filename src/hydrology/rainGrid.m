function field=rainGrid(f,start_s,end_s)
%RAINGRID Query compiled fields at one time or over a complete step.
% rainGrid(f,t) returns mm/h. rainGrid(f,t0,t1) returns integrated depth mm.
% For a future surface source in m/s use depth_mm / (1000 * dt_s).
validateattributes(start_s,{'double'},{'scalar','finite','real'});
if nargin==2
    k=find(f.a<=start_s & start_s<f.b,1);
    if isempty(k), field=zeros(f.shape); return; end
    u=(start_s-f.a(k))/(f.b(k)-f.a(k));
    v=(1-u)*f.left(:,k)+u*f.right(:,k);
else
    validateattributes(end_s,{'double'},{'scalar','finite','real'});
    assert(end_s>=start_s,'Rain:Bounds','Negative step.');
    idx=find(f.b>start_s & f.a<end_s);
    if isempty(idx), field=zeros(f.shape); return; end
    lo=max(start_s,f.a(idx)); hi=min(end_s,f.b(idx));
    u=((lo+hi)/2-f.a(idx))./(f.b(idx)-f.a(idx));
    hours=(hi-lo)/3600;
    v=f.left(:,idx)*((1-u).*hours)+f.right(:,idx)*(u.*hours);
end
if f.spec.spatial, field=reshape(v,f.shape);
else, field=repmat(v,f.shape); end
end
