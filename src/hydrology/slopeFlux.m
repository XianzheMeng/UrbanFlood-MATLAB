function [q,power]=slopeFlux(h,a,b)
%SLOPEFLUX Unit-width downhill discharge (m^2/s) and active exponent.
% a=sqrt(slope)/n, b=g*slope/(3*nu). Empty b requests the Manning baseline.
q=a.*h.^(5/3);
if nargout>1, power=(5/3)*ones(size(h)); end
if ~isempty(b)
    laminar=b.*h.^3;
    if nargout>1, power(laminar<q)=3; end
    q=min(q,laminar);
end
end
