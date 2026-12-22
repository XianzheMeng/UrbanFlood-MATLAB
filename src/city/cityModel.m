function city=cityModel(c)
%CITYMODEL Build static teaching city. All distances in m, stocks in persons or m^3.
% Input jsondecode(config/city.json). Uses a private stream and no UI.
t=terrainGrid(c);
[X,Y]=meshgrid(t.xCenters,t.yCenters);
[V,E,M]=streetGrid(c,X,Y);
t.roadMask=reshape(full(any(M,2)),size(X));
[B,t.buildingID]=buildings(c,V,X,Y);
t.buildingMask=t.buildingID>0;
assert(~any(t.roadMask & t.buildingMask,'all'),'City:Conflict','Building overlaps a street.');
U=X/c.extent_m(1); W=Y/c.extent_m(2);
park=sin(4*pi*U).*cos(3*pi*W)>0 | abs(U-c.channel(1))<c.channel(3);
t.landUse=2-double(park);
t.landUse(t.roadMask)=3; t.landUse(t.buildingMask)=4;
t.roughness=c.roughness(t.landUse);
t.infiltration=c.infiltration_mmph(t.landUse);
[N,Q]=sewer(c,t,V);
t.drainMask=false(size(X)); t.drainMask(N.cellID(N.isInlet))=true;
assert(nnz(t.drainMask)==25 && all(t.roadMask(t.drainMask)),'City:Inlet','Inlet missed street.');
G=graph(E.fromNode,E.toNode,E.length_m,height(V));
assert(max(conncomp(G))==1,'City:Connectivity','Disconnected road graph.');
node=c.shelterNodes(:);
assert(all(c.capacityShares>0) && abs(sum(c.capacityShares)-1)<1e-9,'City:Share','Invalid shares.');
capacity=ceil(sum(B.persons)*c.reserveFactor*c.capacityShares(:));
S=table((1:numel(node))',node,V.x_m(node),V.y_m(node),capacity,zeros(size(node)),capacity,...
    true(size(node)),repmat("UNASSESSED",size(node)),...
    'VariableNames',{'ID','node','x_m','y_m','capacity','occupied','available','open','safety'});
nodeDist=distances(G,1:height(V),node);
D=nodeDist(B.exitNode,:)+B.access_m;
R=serviceRadius(D,B.persons,capacity);
[~,nearest]=min(D,[],2);
S.nearestDemand=accumarray(nearest,B.persons,[height(S) 1]);
S.assigned=sum(R.assignment,1)';
B.unassigned=B.persons-sum(R.assignment,2);
city=struct('cfg',c,'terrain',t,'nodes',V,'roads',E,'cellToRoad',M,'buildings',B,...
    'drains',N,'pipes',Q,'shelters',S,'distance_m',D,'service',R);
end

function [B,mask]=buildings(c,V,X,Y)
% Each block has four sources; the near corner is its street connection.
stream=RandStream('mt19937ar','Seed',c.seed);
mask=zeros(size(X)); data=zeros(64,10); k=0; m=c.module_m;
for col=1:4
    for row=1:4
        for a=0:1
            for b=0:1
                k=k+1; corner=row+b+5*(col+a-1);
                x=V.x_m(corner); y=V.y_m(corner);
                centre=[x y]+[1-2*a 1-2*b].* ...
                    [abs(V.x_m(corner+5*(1-2*a))-x),abs(V.y_m(corner+1-2*b)-y)]/4;
                side=m*c.buildingModules(randi(stream,numel(c.buildingModules),2,1));
                origin=m*round((centre-side'/2)/m);
                I=X>=origin(1) & X<origin(1)+side(1) & Y>=origin(2) & Y<origin(2)+side(2);
                assert(any(I,'all') && ~any(mask(I)),'City:Footprint','Missing or overlapping building.');
                mask(I)=k;
                typ=randi(stream,3);
                floors=randi(stream,[2 c.maxFloors(typ)]);
                cap=floor(prod(side)*floors/c.areaPerPerson_m2(typ));
                ratio=c.occupancy(1)+diff(c.occupancy)*rand(stream);
                data(k,:)=[k origin side' typ floors cap floor(ratio*cap) corner];
            end
        end
    end
end
B=array2table(data,'VariableNames',{'ID','west_m','south_m','width_m','height_m','type',...
    'floors','capacity','persons','exitNode'});
B.x_m=B.west_m+B.width_m/2; B.y_m=B.south_m+B.height_m/2;
B.area_m2=B.width_m.*B.height_m;
B.access_m=abs(B.x_m-V.x_m(B.exitNode))+abs(B.y_m-V.y_m(B.exitNode));
end

function [N,Q]=sewer(c,t,V)
% Route laterals to central spine, then tank and pump discharge.
id=(1:27)'; x=[V.x_m(1:25);repmat(V.x_m(11),2,1)];
y=[V.y_m(1:25);c.poolY*c.extent_m(2);0];
cellID=sub2ind(size(t.Z),1+floor(y/t.dy),1+floor(x/t.dx));
d=abs(x-x(11))+y;
invert=min(t.Z(cellID)-c.cover_m-c.pipeGrade*d)+c.pipeGrade*d;
capacity=[repmat(c.well_m3,25,1);c.pool_m3;0];
kind=[repmat("inlet",25,1);"tank+pump";"outfall"];
N=table(id,x,y,cellID,kind,id<=25,invert,capacity,zeros(27,1),invert,...
    c.pump_m3ps*(id==26),'VariableNames',{'ID','x_m','y_m','cellID','kind','isInlet',...
    'invert_m','capacity_m3','volume_m3','level_m','pumpMax_m3ps'});
a=(1:26)'; b=[(6:15)';26;(11:14)';(11:20)';27];
len=hypot(x(a)-x(b),y(a)-y(b));
diam=c.pipeDiameter_m(1+(a>=11 & a<=15 | a==26));
s=(invert(a)-invert(b))./len;
assert(all(s>0),'City:Grade','Non-descending pipe.');
q=(pi*diam.^2/4).*(diam/4).^(2/3).*sqrt(s)/c.pipeN;
q(end)=c.pump_m3ps;
Q=table(a,a,b,len,diam,c.pipeN*ones(size(a)),s,q,zeros(size(a)),a==26,...
    'VariableNames',{'ID','from','to','length_m','diameter_m','roughness','grade',...
    'nominal_m3ps','flow_m3ps','pumped'});
end
