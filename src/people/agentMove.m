function [done,travel]=agentMove(progress,length_m,velocity,dt)
%AGENTMOVE Continuous distance within a time slice, stopping at next node.
assert(dt>0 && all(isfinite(velocity) & velocity>=0) && all(progress>=0 & progress<=length_m),...
    'Agent:Move','Invalid speed or position.');
travel=min(length_m,progress+velocity.*dt); done=travel>=length_m;
end
