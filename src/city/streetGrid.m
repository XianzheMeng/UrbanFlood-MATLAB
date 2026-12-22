function [V,E,M]=streetGrid(c,X,Y)
%STREETGRID Undirected streets, SI units. M(cell,edge) records all memberships.
x=c.roadX*c.extent_m(1); y=c.roadY*c.extent_m(2);
assert(numel(x)==5 && numel(y)==5 && all(diff(x)>0) && all(diff(y)>0),'City:Road','Need 5x5 ordered roads.');
[A,B]=meshgrid(x,y);
V=table((1:27)',[A(:);0;c.extent_m(1)],[B(:);y(3);y(3)], ...
    'VariableNames',{'nodeID','x_m','y_m'});
k=reshape(1:25,5,5);
fromNode=[reshape(k(:,1:4),[],1);reshape(k(1:4,:),[],1);26;23];
toNode=[reshape(k(:,2:5),[],1);reshape(k(2:5,:),[],1);3;27];
a=V.x_m(fromNode); b=V.y_m(fromNode);
dx=V.x_m(toNode)-a; dy=V.y_m(toNode)-b;
length_m=hypot(dx,dy);
main=(a==x(3) & dx==0) | (b==y(3) & dy==0);
width_m=c.width_m(1+main);
capacity_persons_per_min=c.capacity_per_min(1+main);
n=numel(a); edgeID=(1:n)'; gridCells=cell(n,1);
for e=1:n
    % Half-open strips. At a crossing the same cell can touch several edges.
    w=width_m(e)/2;
    I=find(X>=a(e)-w & X<a(e)+dx(e)+w & Y>=b(e)-w & Y<b(e)+dy(e)+w);
    assert(~isempty(I),'City:Resolution','Road lost on coarse grid.');
    gridCells{e}=I;
end
rows=vertcat(gridCells{:}); cols=repelem(edgeID,cellfun(@numel,gridCells));
M=sparse(rows,cols,ones(size(rows)),numel(X),n);
freeSpeed_mps=c.speed_mps*ones(n,1); baseRisk=zeros(n,1);
currentDepth_m=zeros(n,1); currentSpeed_mps=freeSpeed_mps;
openFlag=true(n,1); closureReason=strings(n,1);
E=table(edgeID,fromNode,toNode,length_m,width_m,main,freeSpeed_mps,...
    capacity_persons_per_min,baseRisk,gridCells,currentDepth_m,currentSpeed_mps,openFlag,closureReason);
end
