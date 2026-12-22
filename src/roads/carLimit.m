function kmh=carLimit(mm,c)
%CARLIMIT Standing-water speed proxy (Pregnolato et al. 2017, Eq. 4).
% Saturate at closure to prevent polynomial extrapolation to higher speeds.
assert(all(mm>=0 & isfinite(mm),'all'));
kmh=max(0,polyval(c.poly,mm));
kmh(mm>=c.vehicleCutoff_mm)=0;
end

