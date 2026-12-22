function f=buildRain(spec,cfg,terrain)
%BUILDRAIN Compile a profile on an equal-area grid. Synthetic scenario only.
% Space-varying fields store two endpoint rates per interval, in mm/h.
p=rainProfile(spec.profile);
assert(abs(p.total_mm-spec.total_mm)<=cfg.precision.depth_mm && ...
    abs(p.peak_mmph-spec.peak_mmph)<=cfg.precision.intensity_mmph,...
    'Rain:Contract','Profile and configured totals or peaks differ.');
validateattributes(cfg.clock.anchor_s,{'double'},{'scalar','finite','positive'});
f.spec=spec; f.p=p; f.cell_m2=terrain.dx*terrain.dy;
f.x=terrain.xCenters; f.y=terrain.yCenters; f.shape=[numel(f.y),numel(f.x)];
f.a=p.a; f.b=p.b; f.left=p.left'; f.right=p.right';
if ~spec.spatial, return; end
cloud=cfg.spatial.clouds; base=cfg.spatial.background;
assert(size(cloud,2)==7 && all(isfinite(cloud),'all') && all(cloud(:,5:6)>0,'all') && ...
    all(cloud(:,7)>=0) && isfinite(base) && base>0,'Rain:Clouds','Invalid storm geometry.');
stream=RandStream('mt19937ar','Seed',spec.seed);
f.offset_m=cfg.spatial.jitter_m*(2*rand(stream,size(cloud,1),2)-1);
[X,Y]=meshgrid(f.x,f.y);
n=ceil((p.b-p.a)/cfg.clock.anchor_s);
f.a=zeros(sum(n),1); f.b=f.a;
f.left=zeros(numel(X),sum(n)); f.right=f.left;
k=0;
for j=1:numel(n)
    ts=linspace(p.a(j),p.b(j),n(j)+1);
    rates=linspace(p.left(j),p.right(j),n(j)+1);
    for i=1:numel(ts)
        tau=(ts(i)-p.a(1))/(p.b(end)-p.a(1));
        centre=(1-tau)*cloud(:,1:2)+tau*cloud(:,3:4)+f.offset_m;
        W=base*ones(size(X));
        for b=1:size(cloud,1)
            W=W+cloud(b,7)*exp(-0.5*(((X-centre(b,1))/cloud(b,5)).^2+...
                ((Y-centre(b,2))/cloud(b,6)).^2));
        end
        Rxy=W(:)/mean(W,'all');
        value=rates(i)*Rxy;
        assert(all(value>=0) && abs(mean(value)-rates(i))<=cfg.precision.intensity_mmph,...
            'Rain:Normalization','Invalid spatial average or intensity.');
        if i>1
            f.right(:,k)=value; f.b(k)=ts(i);
        end
        if i<=n(j)
            k=k+1; f.a(k)=ts(i); f.left(:,k)=value;
        end
    end
end
end
