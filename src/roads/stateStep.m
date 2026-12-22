function [state,cap,reason]=stateStep(depth,speed,previous,elapsed,c)
%STATESTEP Depth (m), speed (m/s), preceding tier and age (s) -> tier, capacity fraction, cause.
assert(isscalar(depth) && isscalar(speed) && isscalar(elapsed) && ...
    all(isfinite([depth speed elapsed])) && min([depth speed elapsed])>=0,'Road:Input','Invalid sample.');
names=string(c.states); cur=find(names==string(previous));
assert(isscalar(cur),'Road:State','Unknown state.');
d=1+sum(depth>=c.depth_m);
v=1+(speed>=c.speed_mps(1))*2+(speed>=c.speed_mps(2));
tier=max(d,v);
if tier==cur
    reason="steady";
elseif elapsed<c.minHold_s && (tier<cur || c.holdOnRise)
    tier=cur; reason="hold";
elseif tier<cur
    % The depth AND velocity must both permit recovery. No tier skipping.
    if depth<=c.releaseDepth_m(cur-1) && speed<=c.releaseSpeed_mps(cur-1)
        tier=cur-1; reason="release";
    else
        tier=cur; reason="hysteresis";
    end
elseif d==v
    reason="depth+speed";
elseif d>v
    reason="depth";
else
    reason="speed";
end
state=names(tier);
cap=c.walkFactor(tier)*c.widthFactor(tier);
end
