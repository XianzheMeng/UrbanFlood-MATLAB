function app=start_app(visible)
%START_APP Launch from the project root. Never opens an external service.
if nargin==0,visible='on';end
root=fileparts(mfilename('fullpath'));addpath(root,fullfile(root,'app'),genpath(fullfile(root,'src')));
app=UrbanFloodApp(root,visible);
end
