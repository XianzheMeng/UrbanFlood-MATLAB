function result = demoFloodQuery()
%DEMOFLOODQUERY Read the same two measurements at three simulation times.
% Run from the UrbanFlood directory. No figure or remote service is used.
root = fileparts(mfilename('fullpath'));
oldPath = path;

addpath(root, genpath(fullfile(root,'src')));
controller = SimulationController(root,true,tempname);
shutdown = onCleanup(@() finishDemo(controller,oldPath));
controller.setScenario("S04");
minutes = [28;45;60];
waiting = zeros(size(minutes));
blocked = zeros(size(minutes));
for k = 1:numel(minutes)
    while controller.frame < minutes(k)+1
        controller.step();
    end
    snapshot = controller.getSnapshot();
    q1 = askFlood(controller,"我想知道排队人数");
    q2 = askFlood(controller,"我想知道受阻人数");
    assert(q1.accepted && q1.field=="awaitingEntry" && q1.value==snapshot.waiting)
    assert(q2.accepted && q2.field=="blocked" && q2.value==snapshot.trapped)
    assert(isequaln(snapshot,controller.getSnapshot()))
    waiting(k) = q1.value;
    blocked(k) = q2.value;
    fprintf('%3d min | %s = %d | %s = %d\n',minutes(k),q1.field,q1.value,q2.field,q2.value);
end
result = table(minutes,waiting,blocked);
fprintf('Session log: %s\n',controller.logFile)
end
function finishDemo(controller,oldPath)
% Resolve the controller method before removing src from the search path.
restorePath = onCleanup(@() path(oldPath));
controller.close();
end
