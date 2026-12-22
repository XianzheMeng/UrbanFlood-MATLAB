function [T,coef]=drainBench(src,d)
%DRAINBENCH Rubinato S1. Fit low depths only, hold out the five deepest.
T=readtable(src); h=T.h_m; L=pi*d.benchDiameter_m;
[~,phi]=grateFlow(h,L,pi*d.benchDiameter_m^2/4,1,d.orifice,9.81);
phi=1000*phi; fit=T.row<=d.fitRows;
assert(height(T)==15 && sum(fit)==10 && all(diff(h)>0));
coef=phi(fit)\T.observed_Lps(fit);
T.fit=fit; T.predicted_Lps=coef*phi;
T.residual_Lps=T.predicted_Lps-T.observed_Lps;
T.reference_Lps=d.weir*phi;
T.localCoefficient=T.observed_Lps./phi;
fprintf('S1 C=%.6f. Holdout MAE %.5f L/s vs %.5f L/s for C=0.37.\n',coef,...
    mean(abs(T.residual_Lps(~fit))),mean(abs(T.reference_Lps(~fit)-T.observed_Lps(~fit))));
end
