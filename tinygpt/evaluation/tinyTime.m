function ms=tinyTime(P,D,c)
%TINYTIME One forward pass over 24 characters, batch one, no KV cache.
X=D.X(1:c.timingLength,D.validation(1));ms=zeros(1,c.timingRepeats);
for i=1:8,tinyNet(P,X,[],c,false);end
for i=1:c.timingRepeats
    t=tic;
    for j=1:5,tinyNet(P,X,[],c,false);end
    ms(i)=toc(t)*200;
end
end
