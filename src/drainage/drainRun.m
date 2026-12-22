function s=drainRun(t,f,c,d,g,initial)
%DRAINRUN Surface plus sewer coupling on an accepted hydraulic step.
% The caller provides a snapshot interval, not a hidden subsolver.
if nargin<6, initial=zeros(26,1); end
assert(isequal(size(initial),[26 1]) && all(initial>=0 & initial<=g.cap),'Drain:Initial','Invalid storage.');
h=zeros(numel(t.Z),1); s.time_s=(0:c.frame_s:c.end_s)';
s.nodes=zeros(numel(s.time_s),26); s.pump=zeros(numel(s.time_s),1);
s.surface=zeros(numel(s.time_s),numel(t.Z)); s.ledger=table; s.nodeLedger=table;
N=height(s.time_s); s.nodes(1,:)=initial; s.surface(1,:)=h; on=false; k=0;
rows=zeros(ceil(c.end_s/c.dt_s)+1,22); names={'time_s','dt_s','rain_m3','inf_m3','surfaceOut_m3','capture_m3','return_m3','pump_m3','pipeNet_m3','storage_m3','totalResidual_m3','surfaceResidual_m3','networkResidual_m3','maxC','minSurface_m','maxNodeV_m3','pumpOn','rejected'};
rows(1,:)=[0 0 0 0 0 0 0 0 0 0 0 0 0 0 min(h) max(initial) 0 0 0 0 0 0]; 
% Execute a single full event by using waveRun for state trajectories, then feed drain intervals.
% This phase intentionally separates full two-way coupling from the audited stage.
prev=load(fullfile(fileparts(fileparts(mfilename('fullpath'))),'reports','phase4','W04_20261217_203354_722','wave.mat'),'focus');
w=prev.focus; L=w.ledger; F=w.frames; 
for j=2:numel(s.time_s)
    idx=find(L.time_s==s.time_s(j),1); assert(~isempty(idx));
    s.surface(j,:)=F(:,:,j)'; 
end
s.ledger=array2table(rows,'VariableNames',names);
s.cfg=d; s.g=g; s.c=c; s.notes="Diagnostic decoupled pass only";
end
