function out=phase12_all
%PHASE12_ALL Recompute all engineering checks. No visible UI or external service.
root=fileparts(mfilename('fullpath'));out=fullfile(root,'reports','phase12',...
    "R12_"+string(datetime('now','Format','yyyyMMdd_HHmmss_SSS')));
[ok,~,id]=mkdir(out);assert(ok&&isempty(id));disp(out);
app_tests(out);app_validation(out);app_observed(out);app_inlet_audit(out);
app_figure(out,out);app_ui_tests(out);
verify_app(out);
end
