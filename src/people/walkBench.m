function [fit,T]=walkBench(file,c)
%WALKBENCH Fit monotone normalized walking speed using only odd-depth means.
T=readtable(file,'TextType','string');
use=T.subset=="fit"; d=T.depth_m; y=T.mean_mps;
assert(all(d>0 & y>0 & y<c.reference_mps) && nnz(use)>=2,'Agent:Data','Invalid speed table.');
a=[ones(nnz(use),1),log(d(use))]\log(c.reference_mps./y(use)-1);
fit=struct('b',exp(a(1)),'p',a(2),'limit_m',max(d(use)));
assert(fit.b>0 && fit.p>0);
T.model_mps=c.reference_mps./(1+fit.b*d.^fit.p);
T.error_mps=T.model_mps-y;
fit.mae=mean(abs(T.error_mps(~use))); fit.passed=fit.mae<=c.benchmarkTol_mps;
end
