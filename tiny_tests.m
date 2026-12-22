function tiny_tests(out)
%TINY_TESTS Regression suite for Phase 11, including prior numerical modules.
root=fileparts(mfilename('fullpath'));suite=testsuite(fullfile(root,'tests','unit','testTiny.m'));
for name=["Decision","Control","Route","People","Road","Drain","Wave","Surface","Rain","City"]
    suite=[suite testsuite(fullfile(root,'tests','unit',"test"+name+".m"))]; %#ok<AGROW>
end
r=run(suite);disp({r(~[r.Passed]).Name});assertSuccess(r);
tests=table(string({r.Name})',[r.Passed]',[r.Failed]',[r.Incomplete]',[r.Duration]',...
    'VariableNames',{'test','passed','failed','incomplete','duration_s'});
writetable(tests,fullfile(out,'tests.csv'));
end
