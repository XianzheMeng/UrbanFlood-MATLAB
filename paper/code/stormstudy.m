function stormstudy(out)
%STORMSTUDY Select, integrate and sanity-check all hydraulic experiments.
% Re-run into a new folder. Existing complete cases serve as restart points.
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(genpath(fullfile(root,'src')));if ~isfolder(out),mkdir(out);end
B=studyInputs(root);assert(isequal(size(B.city.terrain.Z),[100 100]));
disp(B.person.fit);disp(B.city.shelters);disp(height(B.city.buildings));
% Each variation of storage preserves depth and fractional switch set-points.
plan=[(1:5)' repmat([100 2200 0],5,1);4 0 2200 0;4 25 2200 0;4 150 2200 0;
      4 100 220 0;4 100 550 0;4 100 1100 0;4 100 2200 13];
writetable(array2table(plan,'VariableNames',{'storm','pumpPct','tank_m3','disabled'}),fullfile(out,'plan.csv'));
for j=[4 2 3 1 5 6:12]
    file=fullfile(out,"H"+j+".mat");if isfile(file),continue;end
    id="S0"+plan(j,1);X=liveInit(B,id,plan(j,2),100,plan(j,4));g=X.g;g.cap(26)=plan(j,3);
    g.area(26)=g.cap(26)/g.depth(26);g.on=g.cfg.onFraction*g.cap(26);g.off=g.cfg.offFraction*g.cap(26);X.g=g;
    A=zeros(121,9);frames=zeros(100,100,3);t=tic;
    for k=2:121
        X=liveWater(X,B);X.k=k;X=liveRoad(X,B);
        A(k,:)=[k-1 nnz(X.h>=.05)*B.m.A max(X.h) X.total(5) X.total(6) X.error nnz(X.R.stateCode(k,:)==4) X.total(1) X.total(4)];
        if ismember(k,[25 46 61]),frames(:,:,find(k==[25 46 61]))=reshape(X.h,100,100);end
    end
    R=X.R;assert(abs(X.total(1)-X.f.p.total_mm*1000)<1e-6);
    if j==4
        parent=B.reference;assert(isequal(parent.stateCode,R.stateCode)&&isequal(parent.depth_m,R.depth_m));
    end
    T=array2table(A,'VariableNames',{'minute','wet_m2','depth_m','pump_m3','overflow_m3','residual_m3','closed','rain_m3','capture_m3'});
    T.rainRate=X.L.rain(:);T.slow=sum(R.stateCode==2,2);T.limited=sum(R.stateCode==3,2);
    T.lostCap=1-sum(R.capacity_ppm,2)/sum(R.capacity_ppm(1,:));
    writetable(T,fullfile(out,"H"+j+".csv"));secs=toc(t);cfg=plan(j,:);
    save(file,'R','frames','cfg','secs');disp([j secs max(A(:,2:3)) A(end,4:6)]);
end
end

