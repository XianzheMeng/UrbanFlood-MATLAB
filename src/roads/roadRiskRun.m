function [R,S]=roadRiskRun(root)
%ROADRISKRUN Reconstruct the flow at saved instants without advancing it.
[city,c,h,z,ref]=roadInputs(root);
mesh=waveMesh(city.terrain,h); r=city.roads; t=z.frameTimes(:);
[D,V,A,H]=extract(z,mesh,h,city,c);
[U,W]=extract(ref,mesh,h,city,c);
[B,why]=roadTimeline(t,D,V,c);
walk=r.freeSpeed_mps'.*c.walkFactor(B);
cap=r.capacity_persons_per_min'.*c.walkFactor(B).*c.widthFactor(B);
% Use the local maximum for the motor vehicle curve. The shared road closure
% is an additional administrative constraint on both networks.
free=reshape(c.vehicleFree_kmh(1+double(r.main)),1,[]);
car=min(free,carLimit(1000*H,c)); car(B==4)=0;
R=struct('time_s',t,'depth_m',D,'meanDepth_m',A,'maxDepth_m',H,'speed_mps',V,...
    'stateCode',B,'capacity_ppm',cap,'walk_mps',walk,'travel_s',durationSec(r,walk),...
    'car_kmh',car,'carTravel_s',durationSec(r,car/3.6),'reasons',why,'roads',r,...
    'cfg',c,'city',city,'stateNames',string(c.states));
% Independent, identical-rate stress tests on each link, never actual evacuee counts.
active=t(1:end-1)>=c.probeBegin_min*60 & t(1:end-1)<c.probeEnd_min*60;
flow=floor(c.probeFraction*r.capacity_persons_per_min');
R.probe=roadProbe(t,cap(1:end-1,:),active.*flow);
[~,R.mapIndex]=max(double(B==4)*r.length_m);
[~,R.probeIndex]=max(sum(R.probe.queue,1));
% Counterfactuals change one assumption at a time.
S=describe("coupled",t,B,r);
S=[S;describe("noDrain",t,roadTimeline(t,U,W,c),r)];
S=[S;describe("meanDepth",t,roadTimeline(t,A,V,c),r)];
S=[S;describe("maximumDepth",t,roadTimeline(t,H,V,c),r)];
S=[S;describe("depthOnly",t,roadTimeline(t,D,zeros(size(V)),c),r)];
idx=1:2:numel(t);
S=[S;describe("sample120s",t(idx),roadTimeline(t(idx),D(idx,:),V(idx,:),c),r)];
slow=c; slow.holdOnRise=true;
S=[S;describe("holdBoth",t,roadTimeline(t,D,V,slow),r)];
end

function [d,v,a,p]=extract(s,mesh,h,city,c)
d=zeros(numel(s.frameTimes),height(city.roads)); v=d; a=d; p=d;
for k=1:numel(s.frameTimes)
    x=s.frames(:,:,k); [~,~,vel]=waveTransfer(x(:),mesh,h,0);
    [d(k,:),v(k,:),a(k,:),p(k,:)]=roadMetrics(city,x(:),vel,c);
end
end

function tau=durationSec(r,v)
tau=inf(size(v)); use=v>0; L=repmat(r.length_m',size(v,1),1);
tau(use)=L(use)./v(use);
end

function s=describe(caseID,t,B,r)
length_km=double(B==4)*r.length_m/1000;
[peak_km,k]=max(length_km);
s=table(caseID,peak_km,t(k)/60,sum(diff(t).*length_km(1:end-1))/60,...
    nnz(any(B==4)),nnz(diff(B)),nnz(B(end,:)==4),...
    'VariableNames',{'caseID','peakClosed_km','firstPeak_min','km_min','everClosed','changes','finalClosed'});
end

