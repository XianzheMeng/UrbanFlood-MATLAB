function results=verifyChapters
%VERIFYCHAPTERS Cross-check core manuscript quantities from disjoint records.
here=fileparts(mfilename('fullpath'));root=fileparts(here);
rd=@(folder,n)readtable(fullfile(root,folder,n+".csv"),'TextType','string');
p=@(n)rd('paper/data',n);s=@(n)rd('supplement/data',n);
c=@(n)rd('reports/phase1/C01_20261217_170419_265',n);
e=c("roads");n=c("nodes");b=c("assignment");sites=c("shelters");
assert(height(e)==42 && height(n)==27 && sum(e.length_m)==8430);
x=b{:,7:10};dist=b{:,3:6};N=sum(b.demand);
assert(all(sum(x,2)==b.demand) && all(sum(x)'<=sites.capacity) && N==10925)
assert(max(dist(x>0))==895 && sum(b.demand(min(dist,[],2)>890))==488)
deficit=zeros(2,1);radius=[890 895];
for j=1:2
    for idx=0:15
        chosen=logical(bitget(idx,1:4));
        compulsory=~any(dist(:,~chosen)<=radius(j),2);
        deficit(j)=max(deficit(j),sum(b.demand(compulsory))-sum(sites.capacity(chosen)));
    end
end
assert(isequal(deficit,[488;0]));
A=p("H2");B=p("H4");assert(all(A.minute==B.minute)&&height(A)==121);
assert(max(abs(A.rain_m3-B.rain_m3))<1e-6 && abs(A.rain_m3(end)-30000)<1e-6)
assert(max(A.wet_m2)==79900 && max(B.wet_m2)==78100)
assert(abs(A.lostCap(46)-.38)<1e-6 && B.closed(46)==4)
X=s("cross45");m=X{:,2:end};assert(sum(m,'all')==N && isequal(m(4,2:6),[0 48 3 37 0]));
T=s("paired_states");assert(height(T)==30 && all(T.queue<0 & T.extraUnfinished>0));
assert(all(T.queue45ToBlock45==0 & T.queueBeforeBlockUniform==0 & T.queueBeforeBlockMoving==0));
assert(sum(T.missedOnlyMoving)==3584 && sum(T.missedOnlyUniform)==5 && all(T.missedOnlyMovingEdge==T.missedOnlyMoving));
G=s("groups");Q=s("mean_profile_delta");E=s("edge_effects");
% Integral of unfinished people: the difference is minus the arrival difference.
integral=-sum(Q.state5)/6;timeDiff=mean(T.total);
assert(abs(integral-timeDiff)<1e-6 && abs(sum(G.total(1:4))-timeDiff)<1e-6);
assert(abs(sum(E.estimate)-mean(T.edgeBlock))<1e-6);
g=s("near_gate");gain=reshape(g.netGain,5,3);
assert(isequal(mean(gain),[2.6 8.8 2.6]) && all(gain(:,2)>max(gain(:,[1 3]),[],2)))
M=p("paired");a=sortrows(M(M.arm=="mpc",:),'seed');b=sortrows(M(M.arm=="fixed",:),'seed');
assert(isequal(a.seed,b.seed,T.seed));
d=a.total_person_min-b.total_person_min;extra=b.arrived-a.arrived;
lambda=-mean(d)/mean(extra);assert(abs(lambda-784.09)<.02);
assert(all(extra>0 & d<0));
H=p("errors");ok=round(H.tokens.*H.accuracy);assert(isequal(ok,[126;2314;64]));
J=p("case1");assert(J.arrived(39)-J.arrived(29)==3962);
vals=[N;sum(e.length_m);deficit;max(abs(A.rain_m3-B.rain_m3));max(A.wet_m2);max(B.wet_m2);...
    sum(T.missedOnlyMoving);sum(T.missedOnlyUniform);mean(T.extraUnfinished);integral;timeDiff;mean(T.queue);...
    mean(T.edgeBlock);100*E.estimate(25)/sum(E.estimate);mean(gain)';mean(d);mean(extra);lambda;sum(ok);ok(1)];
key=["population";"road_length_m";"deficit890";"deficit895";"rain_gap_m3";"uniform_area_peak_m2";"moving_area_peak_m2";...
    "only_uniform";"only_moving";"extra_unfinished";"integral_min";"time_sum_min";"queue_delta_min";"edge_delta_min";...
    "edge25_share_pct";"off_gain249";"off_gain250";"off_gain251";"mpc_time_min";"mpc_extra";"lambda_min";"correct_chars";"correct_digits"];
C=p("population");assert(isequal(C.queuePeak,[25;133;782]));
F=rd("reports/phase5/D05_20261218_082356_702","summary");
assert(isequal(round(F.captureTotal_m3,2),[1189.09;1188.89;307.15;1191.08]));
assert(sum(F.steps)==28800 && max(F.maxResidualAbs_m3)<1.28e-10);
R=rd("reports/phase6/R06_20261218_093051_155","sensitivity");
assert(isequal(R.km_min(1:5),[72.15;72.93;10.44;108.60;62.81]));
W=rd("reports/phase7/A07_20261218_103155_998","benchmark");
assert(round(mean(abs(W.error_mps(W.subset=="check"))),4)==.0144);
P=rd("reports/phase9/M09_20261218_143221_262","candidates");
assert(sum(P.valid)==559 && sum(P.executed)==120);
L=rd("reports/phase10/X10_20261218_155427_890","windows");
assert(height(L)==111 && round(mean(abs(L.microError)),2)==8.41 && round(mean(abs(L.groupError)),2)==274.98);
assert(L.micro(29)==3963 && L.group(29)==3630 && L.simulation(29)==3962);
assert(round(mean(a.mean_min-b.mean_min),3)==-2.754);
key=[key;"peak_queue_half";"peak_queue_three_quarters";"peak_queue_all";"capture_lowpump_m3";"capture_smalltank_m3";"valid_candidates";"micro_mae";"group_mae"];
vals=[vals;C.queuePeak;F.captureTotal_m3([2 4]);sum(P.valid);mean(abs(L.microError));mean(abs(L.groupError))];
results=table(key,vals);writetable(results,fullfile(here,'正文数值复核.csv'));disp(results)
end

