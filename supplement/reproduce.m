function reproduce
%REPRODUCE Start in supplement. Inputs are archived hydraulic states at 1-min intervals.
% The included package has no prior MAT results under supplement/data.
% Existing trial files are checkpoints for this exact configuration.
here=fileparts(mfilename('fullpath'));
addpath(fullfile(here,'code'));
trackStudy;
analyseTracks;
trackStudy(24108:24112,[249 251],[2 4 12]);
trackStudy(24108:24112,250,12);
nearGate;
groupAudit;
plotTracks;
end


