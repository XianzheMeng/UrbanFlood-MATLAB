function app_tests(out)
%APP_TESTS Previous numerical suites plus controller and project contracts.
root=fileparts(mfilename('fullpath'));suite=testsuite(fullfile(root,'tests','unit','testApp.m'));
for name=["Tiny","Decision","Control","Route","People","Road","Drain","Wave","Surface","Rain","City","PhaseZero"]
    suite=[suite testsuite(fullfile(root,'tests','unit',"test"+name+".m"))]; %#ok<AGROW>
end
r=run(suite);disp({r(~[r.Passed]).Name});
tests=table(string({r.Name})',[r.Passed]',[r.Failed]',[r.Incomplete]',[r.Duration]',...
    'VariableNames',{'test','passed','failed','incomplete','duration_s'});
writetable(tests,fullfile(out,'tests.csv'));assertSuccess(r);
end
