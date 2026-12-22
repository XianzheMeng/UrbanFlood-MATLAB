function verify_app(out)
%VERIFY_APP Inspect evidence, test archived inputs, and smoke-test both launchers.
root=fileparts(mfilename('fullpath'));addpath(root,fullfile(root,'app'),genpath(fullfile(root,'src')));
if nargin==0
    d=fullfile(root,'reports','phase12');
    u=fullfile(d,'U12_20261219_113938');e=fullfile(d,'E12_20261218_203201');
    t=fullfile(d,'T12_20261218_204044');i=fullfile(d,'I12_20261218_203927');o=fullfile(d,'O12_20261218_203950');
    m=readtable(fullfile(d,'checksums.csv'),'TextType','string','VariableNamingRule','preserve');
    for j=1:height(m)
        assert(strcmpi(shaRain(fullfile(root,m.file(j))),m.sha256(j)),'Hash mismatch %s',m.file(j));
    end
else
    u=out;e=out;t=out;i=out;o=out;
end
T=readtable(fullfile(t,'tests.csv'));assert(height(T)>=188&&all(T.passed==1)&&~any(T.failed|T.incomplete));
D=readmatrix(fullfile(e,'differences.csv'));assert(isequal(D(:,1),(0:120)')&&all(D(:,2:end)==0,'all'));
C=readtable(fullfile(e,'cases.csv'));assert(height(C)==8&&all(C.arrived+C.unresolved==10925)&&max(C.residual_m3)<1e-6);
for j=1:8
    track=readmatrix(fullfile(e,"case"+j+".csv"));assert(isequal(track(:,1),(0:120)')&&track(end,6)==C.arrived(j));
    info=imfinfo(fullfile(u,"UI"+j+".png"));assert(info.Width>=1200&&info.Height>=740);
end
P=readtable(fullfile(i,'paired.csv'));assert(height(P)==10925&&sum(P.offArrived-P.baseArrived)==C.arrived(8)-C.arrived(1));
H=readtable(fullfile(o,'hours.csv'),'TextType','string');assert(height(H)==144&&all(H.status=="PASS"));
O=readtable(fullfile(o,'observed.csv'));assert(height(O)==2&&all(O.residual_m3<1e-6)&&all(abs(O.rainVolume_m3-1000*(O.hour1_mm+O.hour2_mm))<1e-6));
S=load(fullfile(u,'snapshot.mat'));assert(S.before.time_s==1680&&S.before.arrived==4053);
log=string(fileread(fullfile(u,'hidden','events.jsonl')));
assert(count(log,'"kind":"ERROR"')==1&&contains(log,'UI:Prompt')&&contains(log,'"code":"SIMULATED"')&&contains(log,'"kind":"CLOSE"'));
n=numel(timerfindall('Name','UrbanFloodMinute'));a=start_app('off');guard=onCleanup(@()delete(a));
a.act("step");assert(a.Controller.frame==2);clear guard
if ~usejava('desktop')
    host=FloodTwin;guard=onCleanup(@()delete(host));b=host.UIFigure.UserData;
    assert(strcmp(host.UIFigure.Visible,'off'));b.act("step");assert(b.Controller.frame==2);clear guard
end
assert(numel(timerfindall('Name','UrbanFloodMinute'))==n);disp("PHASE12_VERIFIED")
end

