function [t,f]=waveBox(z,dx,dy,rate,n)
%WAVEBOX Impervious rectangular benchmark with no roofs or upstream inflow.
t=struct('Z',z,'dx',dx,'dy',dy,'outlet',1,'roughness',n*ones(size(z)),...
    'landUse',3*ones(size(z)),'infiltration',zeros(size(z)),...
    'roadMask',true(size(z)),'buildingMask',false(size(z)),'buildingID',zeros(size(z)));
f=struct('shape',size(z),'a',0,'b',1e7,'left',rate,'right',rate,'spec',struct('spatial',false));
end
