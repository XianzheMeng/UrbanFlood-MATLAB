function build_app_host()
%BUILD_APP_HOST Optional R2024a packaging only. No serializer used at runtime.
root=fileparts(fileparts(mfilename('fullpath')));
f=uifigure('Visible','off','Name','城市暴雨内涝与疏散仿真','Position',[30 40 1280 778],'Color',[.94 .96 .97]);
guard=onCleanup(@()delete(f));
addprop(f,'DesignTimeProperties');f.DesignTimeProperties=appdesigner.internal.model.DesignTimeProperties();
f.DesignTimeProperties.CodeName='UIFigure';
s=appdesigner.internal.serialization.MLAPPSerializer(fullfile(root,'FloodTwin.mlapp'),f);
s.OverwriteTargetFile=true;s.ClassName='FloodTwin';
body={'root=fileparts(mfilename(''fullpath''));'; ...
    'addpath(root,fullfile(root,''app''),genpath(fullfile(root,''src'')));'; ...
    'vis=''off'';if usejava(''desktop''),vis=''on'';end'; ...
    'app.UIFigure.UserData=UrbanFloodApp(root,vis,[],app.UIFigure);'};
s.StartupCallback=struct('Name','startupFcn','Code',{body});
code=["classdef FloodTwin < matlab.apps.AppBase"
    "    properties (Access = public)"
    "        UIFigure matlab.ui.Figure"
    "    end"
    "    methods (Access = private)"
    "        function startupFcn(app)"
    "            "+string(body)
    "        end"
    "        function createComponents(app)"
    "            app.UIFigure=uifigure('Visible','off','Position',[30 40 1280 778],'Name','城市暴雨内涝与疏散仿真','Color',[.94 .96 .97]);"
    "        end"
    "    end"
    "    methods (Access = public)"
    "        function app=FloodTwin"
    "            createComponents(app);registerApp(app,app.UIFigure);"
    "            runStartupFcn(app,@startupFcn);"
    "            if nargout==0,clear app;end"
    "        end"
    "        function delete(app)"
    "            if ~isempty(app.UIFigure)&&isvalid(app.UIFigure)"
    "                child=app.UIFigure.UserData;"
    "                if isa(child,'UrbanFloodApp')&&isvalid(child),delete(child);end"
    "                if isvalid(app.UIFigure),delete(app.UIFigure);end"
    "            end"
    "        end"
    "    end"
    "end"];
s.MatlabCodeText=char(join(code,newline));s.save();
end

