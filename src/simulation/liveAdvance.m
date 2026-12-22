function X=liveAdvance(X,B)
%LIVEADVANCE Commit only after hydraulic and pedestrian checks both pass.
assert(X.k<121,'UI:End','仿真已到 120 分钟，请重置');
for offset=10:10:50,X=livePeople(X,B,offset,0);end
X=liveWater(X,B);X.k=X.k+1;X=liveRoad(X,B);X.before=X.people;
X=livePeople(X,B,0,0);
end
