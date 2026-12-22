function P=tinyInit(c,v,d,seed)
%TINYINIT Column-major: each token is a column. Pre-norm, untied readout.
assert(mod(d,c.heads)==0);s=RandStream('mt19937ar','Seed',seed);
w=@(m,n)randn(s,m,n)*sqrt(2/(m+n));
P=struct('token',.04*randn(s,d,v),'pos',.015*randn(s,d,c.context));
for l=1:c.layers
    h=c.expansion*d;
    P.("qkv"+l)=w(3*d,d);P.("out"+l)=w(d,d)/sqrt(2*c.layers);
    P.("up"+l)=w(h,d);P.("down"+l)=w(d,h)/sqrt(2*c.layers);
end
for i=1:2*c.layers+1
    P.("gain"+i)=ones(d,1);P.("shift"+i)=zeros(d,1);
end
P.read=w(v,d);
end
