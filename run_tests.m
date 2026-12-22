function results = run_tests()
%RUN_TESTS Execute only Phase 0 checks. Fail the batch on any missed test.
root = fileparts(mfilename('fullpath'));
suite = testsuite(fullfile(root,'tests','unit','testPhaseZero.m'));
assert(~isempty(suite),'UFD:NoTests','Empty Phase 0 test suite.');
results = run(suite);
summary = table(string({results.Name})', [results.Passed]', ...
    [results.Failed]',[results.Incomplete]',[results.Duration]', ...
    'VariableNames',{'test','passed','failed','incomplete','duration_s'});
out = fullfile(root,'logs',['tests_' char(java.util.UUID.randomUUID()) '.csv']);
writetable(summary,out,'Encoding','UTF-8');
fprintf('Tests: %d total, %d passed, %d failed, %d incomplete\n%s\n', ...
    height(summary),sum(summary.passed),sum(summary.failed), ...
    sum(summary.incomplete),out);
assertSuccess(results);
end
