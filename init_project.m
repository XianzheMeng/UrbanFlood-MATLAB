function ctx = init_project()
%INIT_PROJECT Inspect the local MATLAB installation and prepare run evidence.
%   ctx = init_project() requires no workspace variables. Files are resolved
%   relative to this function. This routine neither launches UI nor runs a model.
%   ctx.stream is a private random stream. Durations are in seconds.
%   Invalid metadata, missing directories and I/O failures raise errors.

timerStart = tic;
root = fileparts(mfilename('fullpath'));
cfgPath = fullfile(root,'config','project.json');
raw = fileread(cfgPath);
cfg = jsondecode(raw);
assert(strcmp(cfg.project,'UrbanFloodDigitalTwin') && cfg.phase == 0, ...
    'UFD:Config','Unexpected project or phase in config/project.json.');
assert(~cfg.simulationEnabled && ~cfg.externalGPT, ...
    'UFD:Scope','Phase 0 does not enable simulation or external tools.');
validateattributes(cfg.masterSeed,{'double'}, ...
    {'scalar','integer','nonnegative','<=',double(intmax('uint32'))});
dirs = strip(readlines(fullfile(root,'config','directories.txt')));
dirs(dirs=="") = [];
% Git does not store empty directories. Create only the two output folders
% that must be completely empty for the initial project checks.
for folder = ["reports/figures","experiments/results"]
    target = fullfile(root,folder);
    if ~isfolder(target)
        [ok,msg] = mkdir(target);
        assert(ok,'UFD:OutputDir','%s',msg);
    end
end
for k = 1:numel(dirs)
    d = dirs(k);
    assert(~isempty(regexp(d,'^[a-z][a-z0-9]*(/[a-z][a-z0-9]*)*$','once')) && ...
        isfolder(fullfile(root,d)), 'UFD:Layout', ...
        'Missing or invalid project directory: %s',d);
end

ctx.root = root;
ctx.config = cfg;
ctx.stream = RandStream(cfg.generator,'Seed',cfg.masterSeed);
meta.configSHA256 = configDigest(raw);
meta.createdLocal = char(datetime('now','TimeZone','local', ...
    'Format',"yyyy-MM-dd'T'HH:mm:ss.SSSXXX"));
meta.release = version('-release');
meta.version = version;
meta.architecture = computer;
meta.matlabRoot = matlabroot;
meta.desktop = usejava('desktop');
meta.directoryCount = numel(dirs);
meta.baseLicense = logical(license('test','MATLAB'));
meta.gpuCount = [];
meta.gpuNote = 'gpuDeviceCount not installed';
if ~isempty(which('gpuDeviceCount'))
    try
        meta.gpuCount = gpuDeviceCount('available');
        meta.gpuNote = 'available count only; no training or benchmark';
    catch err
        meta.gpuNote = err.message; % An optional GPU must not block CPU runs.
    end
end
products = struct2table(ver);
meta.productCount = height(products);
assert(meta.baseLicense && any(strcmp(products.Name,'MATLAB')), ...
    'UFD:MATLAB','MATLAB installation or license check failed.');

% Each invocation owns a fresh folder, even for back-to-back invocations.
meta.runID = ['p0_' char(datetime('now','Format','yyyyMMdd_HHmmss_SSS')) ...
    '_' char(java.util.UUID.randomUUID())];
ctx.runDir = fullfile(root,'logs',meta.runID);
[ok,msg,msgID] = mkdir(ctx.runDir);
assert(ok && isempty(msgID),'UFD:Create','Cannot create fresh log folder: %s',msg);
meta.relativePath = ['logs/' meta.runID];
writetable(products,fullfile(ctx.runDir,'products.csv'),'Encoding','UTF-8');
copyfile(cfgPath,fullfile(ctx.runDir,'project.json'));
meta.elapsedBeforeLog_s = toc(timerStart);
writeJSON(fullfile(ctx.runDir,'environment.json'),meta);
ctx.metadata = meta;
fprintf('Initialized %s | %s | %d products | %d directories\n', ...
    meta.runID,meta.version,meta.productCount,meta.directoryCount);
end

function hex = configDigest(raw)
% SHA-256 of UTF-8 config text. Requires the JVM bundled with MATLAB.
assert(usejava('jvm'),'UFD:JVM','Restart with the MATLAB JVM enabled.');
md = java.security.MessageDigest.getInstance('SHA-256');
md.update(typecast(unicode2native(raw,'UTF-8'),'int8'));
hex = lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end

function writeJSON(file,value)
[fid,msg] = fopen(file,'w','n','UTF-8');
assert(fid>=0,'UFD:Log','Cannot write metadata: %s',msg);
closer = onCleanup(@() fclose(fid));
fprintf(fid,'%s\n',jsonencode(value,'PrettyPrint',true));
end

