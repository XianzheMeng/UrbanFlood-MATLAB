function out=phase11_all
%PHASE11_ALL Rebuild the experiment in a new directory, single CPU thread.
old=maxNumCompThreads(1);cleanup=onCleanup(@()maxNumCompThreads(old));
root=fileparts(mfilename('fullpath'));original=path;restore=onCleanup(@()path(original));
addpath(fullfile(root,'src','visualization'));
out=run_tiny;tiny_tests(out);tiny_evaluate(out);tiny_completion(out);drawTiny(out);verify_tiny(out);
end

