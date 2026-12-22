function b=hortonDepth(f0,fc,k,t,dt)
%HORTONDEPTH Integrated potential infiltration (m). t,dt in s, k in 1/h.
% Caller checks 0 <= fc <= f0 (mm/h) and nonnegative k.
hours=dt/3600;
if k==0
    b=f0*hours/1000;
else
    factor=exp(-k*t/3600)*(-expm1(-k*hours))/k;
    b=(fc*hours+(f0-fc)*factor)/1000;
end
end
