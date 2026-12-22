function app_ui_tests(out)
%APP_UI_TESTS Invoke stored callbacks in an invisible UIFigure. Never auto-confirm a dialog.
root=fileparts(mfilename('fullpath'));addpath(root,fullfile(root,'app'),genpath(fullfile(root,'src')));
c=SimulationController(root,true,fullfile(out,'hidden'));
a=UrbanFloodApp(root,'off',c);guard=onCleanup(@()delete(a));
w=a.widgets;press=@(key)feval(w.(key).ButtonPushedFcn,[],[]);
press("start");assert(c.running&&strcmp(w.apply.Enable,'off'));
watch=tic;
while (c.frame<3||a.busy)&&toc(watch)<40,pause(.1);end
press("pause");f=c.frame;pause(1.1);assert(~c.running&&c.frame==f&&f>=3);
press("step");assert(c.frame==f+1);press("reset");assert(c.frame==1);
a.navigate(2);w.rain.Value='S03';w.pump.Value=0;w.capacity.Value=50;w.inlet.Value=13;
press("apply");press("step");assert(c.scenario=="S03"&&c.frame==2&&c.settings.inletOff==13&&c.settings.pumpPercent==0&&c.settings.roadPercent==50);
w.rain.Value='S04';w.pump.Value=100;w.capacity.Value=100;w.inlet.Value=0;press("apply");
for k=1:28,c.step();end
before=c.getSnapshot();assert(before.arrived==4053);
save(fullfile(out,'snapshot.mat'),'before');disp("MIN28");
for page=1:8
    feval(a.Tabs(page).ButtonPushedFcn,[],[]);assert(strcmp(a.Tabs(page).Enable,'on'));
    if page==6
        press("forecast");press("whatif");press("validate");assert(c.pending~="");press("reject");assert(c.pending=="");
        press("whatif");
        press("ask");assert(contains(w.status.Text,"查询完成"));
    elseif page==7
        for metric=["mean_min","risk_pp","arrived"]
            w.metric.Value=char(metric);feval(w.metric.ValueChangedFcn,[],[]);
        end
    elseif page==8
        w.prompt.Value='';press("generate");assert(contains(w.status.Text,"UI:Prompt"));press("logs");
        w.prompt.Value='模拟记录：';press("generate");assert(contains(w.status.Text,"生成完成"));
    end
    prior=c.getSnapshot();drawnow;pause(1.2);a.refresh();drawnow;pause(.7);drawnow;exportapp(a.UIFigure,fullfile(out,"UI"+page+".png"));
    current=c.getSnapshot();assert(isequaln(current,prior));current.version=before.version;
    assert(isequaln(before,current)&&w.clock.UserData==29);disp(page);
end
denied=c.query("validatePlan",struct('plan',"progressive"));assert(~denied.valid&&c.pending=="");
p=c.query("validatePlan",struct('plan',"risk"));v=c.version;assert(p.valid);
r=c.review(p.proposal,v,"APPROVE");disp(r);
assert(r.mode=="TEST"&&r.code=="SIMULATED"&&r.newArrivals==454&&abs(r.riskIncrement-1830.3836)<.001);
s=c.getSnapshot();s.version=before.version;assert(isequaln(before,s));
repeat=c.review(p.proposal,v,"APPROVE");assert(repeat.code=="DENIED");
press("export");assert(isfile(w.status.Tooltip));
for k=29:120,c.step();end
for page=1:8,a.navigate(page);end
assert(c.frame==121&&strcmp(w.start.Enable,'off')&&strcmp(w.validate.Enable,'off'));
log=fileread(c.logFile);assert(count(string(log),'"kind":"ERROR"')==1&&contains(log,'UI:Prompt')&&contains(log,'TINY'));
assert(contains(log,'forecastRainfallScenario')&&contains(log,'runCounterfactualScenario')&&~contains(log,'"kind":"rejection"'));
disp('UI_PASS')
end




