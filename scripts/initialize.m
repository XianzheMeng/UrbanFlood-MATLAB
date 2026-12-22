% INITIALIZE  Run Phase 0 from any working directory.
% The returned context is named ufdt. No plots or simulation are started.
ufdt = initializeHere();

function context = initializeHere()
root = fileparts(fileparts(mfilename('fullpath')));
savedPath = path;
restorePath = onCleanup(@() path(savedPath));
addpath(root,'-begin');
assert(strcmpi(which('init_project'),fullfile(root,'init_project.m')), ...
    'UFD:Shadowing','Another init_project takes precedence.');
context = init_project();
end
