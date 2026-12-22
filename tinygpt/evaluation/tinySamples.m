function T=tinySamples(a,D)
%TINYSAMPLES All samples are raw model output, never simulation data.
c=a.c;T=table;
for stage=["initial","trained"]
    if stage=="initial",P=a.initial;else,P=a.P;end
    for temp=c.temperatures(:)'
        for rep=1:16
            seed=c.sampleSeed+rep-1;
            [text,ids,stop]=tinyGenerate(P,D,c,c.prompt,temp,seed,c.limit);
            source="模型输出，非仿真事实";prompt=string(c.prompt);
            rawIDs=join(string(ids)," ");if isempty(ids),rawIDs="";end
            z=table(source,stage,temp,seed,prompt,text,stop,rawIDs);
            T=[T;z]; %#ok<AGROW>
        end
    end
end
end
