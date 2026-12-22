function A=verify_drain(src)
%VERIFY_DRAIN Independent audit of surface-sewer ledgers.
root=fileparts(mfilename('fullpath')); old=path; cleanup=onCleanup(@()path(old));
addpath(fullfile(root,'src','hydrology'),fullfile(root,'src','drainage'));
meta=jsondecode(fileread(fullfile(src,'run.json')));
assert(strcmp(shaRain(fullfile(src,'drain.mat')),meta.dataHash) && strcmp(shaRain(fullfile(src,'summary.csv')),meta.summaryHash));
D=load(fullfile(src,'drain.mat'),'S','T','g'); A=table;
for k=1:height(D.S)
 id=D.S.caseID(k); z=load(fullfile(src,id+".mat"),'z'); s=z.z; L=readtable(fullfile(src,id+"_ledger.csv"));
 assert(all(diff(L.time_s)==L.dt_s(2:end)) && L.time_s(end)==7200);
 assert(all(L.minSurface_m>=0) && all(L.maxNodeV_m3<=D.g.cap(26)+1e-8));
assert(max(abs(L.totalResidual_m3))<1e-6 && max(L.maxC)<=.85);
 capture=sum(L.dt_s.*L.capture_m3ps); returns=sum(L.dt_s.*L.return_m3ps); pump=sum(L.pump_m3); overflow=sum(L.overflow_m3);
 assert(abs(capture-D.S.captureTotal_m3(k))<1e-6 && abs(returns-D.S.returnTotal_m3(k))<1e-6 && abs(pump-D.S.pumpTotal_m3(k))<1e-6);
 assert(all(diff(cumsum(L.overflow_m3))>=-1e-12));
 assert(abs(D.S.overflowTotal_m3(k)-overflow)<1e-8);
 A=[A;table(id,height(L)-1,max(abs(L.totalResidual_m3)),capture,returns,pump,overflow,L.storage_m3(end),...
  'VariableNames',{'caseID','steps','maxResidual_m3','capture_m3','return_m3','pump_m3','overflow_m3','endStorage_m3'})]; %#ok<AGROW>
end
B=readtable(fullfile(src,'bench.csv')); assert(height(B)==15 && all(B.fit(1:10)) && ~any(B.fit(11:15)));
fprintf('Verified %d coupling steps, %d scenarios and 15 exchange observations.\n',sum(A.steps),height(A));
end
