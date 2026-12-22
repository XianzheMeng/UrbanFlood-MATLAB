function T=tinyGradCheck(c)
%TINYGRADCHECK Centered finite differences, two directional tests per tensor.
P=tinyInit(c,13,8,2871);X=[2 2;5 6;6 5;5 9;8 1];Y=[5 6;6 5;5 9;8 3;3 1];
[~,G]=tinyNet(P,X,Y,c,true);s=RandStream('mt19937ar','Seed',2872);
step=1e-6;T=table;
for key=string(fieldnames(P))'
    for trial=1:2
        h=randn(s,size(P.(key)));h=h/norm(h,'fro');plus=P;minus=P;
        plus.(key)=P.(key)+step*h;minus.(key)=P.(key)-step*h;
        analytic=sum(G.(key).*h,'all');
        fd=(tinyNet(plus,X,Y,c,false)-tinyNet(minus,X,Y,c,false))/(2*step);
        error=abs(analytic-fd)/max([1 abs(analytic) abs(fd)]);
        T=[T;table(key,trial,analytic,fd,error)]; %#ok<AGROW>
    end
end
assert(max(T.error)<c.gradientTolerance,'Tiny:Gradient','Gradient mismatch');
end
