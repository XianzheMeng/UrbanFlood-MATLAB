function [q,qw,qo]=grateFlow(h,L,a,cw,co,gravity)
%GRATEFLOW Sag-inlet approximation in SI. L excludes the curb side.
qw=cw*L*sqrt(2*gravity)*h.^1.5;
qo=co*a*sqrt(2*gravity*h);
q=min(qw,qo);
end
