function results = reviewPaper
%REVIEWPAPER Check manuscript values and redraw 28 plots from the archive.
% Run in a writable copy. Only the review CSV and figure exports are refreshed.
here = fileparts(mfilename('fullpath'));
root = fileparts(here);
oldPath = path;
restorePath = onCleanup(@() path(oldPath));
addpath(here, fullfile(root,'paper','code'), fullfile(root,'supplement','code'));
results = verifyChapters();
assert(height(results)==31,'Unexpected number of manuscript measures.');
chapterFigures();
paperPlots();
plotTracks();
furtherFigures();
experimentMatrix();
disp('Completed the numerical checks and figure exports.');
end


