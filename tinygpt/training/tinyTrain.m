function row=tinyTrain(folder,c,D,order,d,seed,diagonal)
%TINYTRAIN Exactly one pass over the supplied schedule. No validation tuning.
c.diagonal=diagonal;id="d"+d+"_s"+seed;if diagonal,id=id+"_diagonal";end
p=fullfile(folder,id);[ok,~,flag]=mkdir(p);assert(ok&&isempty(flag));
P=tinyInit(c,D.V,d,seed);initial=P;A=[];N=size(order,2);L=zeros(N,7);
params=sum(structfun(@numel,P));tok=0;t=tic;
history=nan(1+N/c.measureEvery,11);at=0;
for step=0:N
    if step>0
        [X,Y]=tinyBatch(D,order(:,step));
        [P,A,line]=tinyStep(P,A,X,Y,c,N);tok=tok+line(6);
        L(step,:)=[line toc(t)];
    end
    if mod(step,c.measureEvery)==0
        % Fixed diagnostics, 64 training and 64 validation documents.
        tr=tinyEval(P,D,D.train(reshape((0:15)'*32+(1:4),[],1)),c);
        va=tinyEval(P,D,D.validation,c);
        at=at+1;history(at,:)=[step tok tr va toc(t)];
    end
    if step==N/2
        save(fullfile(p,'mid.mat'),'P','A','c','seed','d','step','order','-v7');
    end
end
elapsed=toc(t);vocab=D.vocab;
save(fullfile(p,'final.mat'),'P','initial','A','c','seed','d','step','order','vocab','-v7');
writetable(array2table(L,'VariableNames',{'step','loss','gradientNorm','scale','lr','tokens','seconds'}),fullfile(p,'steps.csv'));
writetable(array2table(history,'VariableNames',{'step','tokens','trainLoss','trainPPL','trainAccuracy','trainN',...
    'valLoss','valPPL','valAccuracy','valN','seconds'}),fullfile(p,'curve.csv'));
tr=tinyEval(P,D,D.train,c);va=tinyEval(P,D,D.validation,c);
row=table(id,d,seed,diagonal,params,tok,elapsed,tr(1),va(1),va(2),va(3),...
    'VariableNames',{'id','width','seed','diagonal','parameters','tokens','elapsed_s','trainLoss','valLoss','valPPL','valAccuracy'});
fprintf('TRAIN %s | %.6f train | %.6f val | %.2fs\n',id,tr(1),va(1),elapsed);
end

