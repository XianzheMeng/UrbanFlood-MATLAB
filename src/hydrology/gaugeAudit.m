function [pairs,summary,editor]=gaugeAudit(folder,settings)
%GAUGEAUDIT NOAA USCRN end-of-period UTC fields 10 (5 min) and 13 (hour).
% Missing hours remain visible; negative and sentinel values never become zero.
start=datetime(settings.startUTC,'InputFormat','yyyy-MM-dd HH:mm','TimeZone','UTC');
h=(1:settings.hours)'; t=start+hours(h); t.Format='yyyy-MM-dd HH:mm';
src=readtable(fullfile(folder,'sources.csv'),'TextType','string','Delimiter',',',...
    'ReadVariableNames',true,'VariableNamingRule','preserve','Encoding','UTF-8');
pairs=table; summary=table; editor=table;
for id=settings.stations(:)'
    [w,lon,lat]=observations(folder,src,"subhourly01",id,start,settings.hours);
    [y,x2,y2]=observations(folder,src,"hourly02",id,start,settings.hours);
    assert(lon==x2 && lat==y2,'Rain:Site','Inconsistent station coordinates.');
    % Keep every 5-minute observation. NaN rows block replay via rainProfile.
    stop=(1:numel(w))'*5;
    editor=[editor;table(repmat(id,size(w)),stop-5,stop,12*w,12*w,w,...
        'VariableNames',{'WBAN','start_min','end_min','left_mmph','right_mmph','observed_mm'})]; %#ok<AGROW>
    v=reshape(w,12,[]); count=sum(isfinite(v),1)';
    model=nan(size(h));
    for i=find(count==12)'
        % Use a piecewise-constant reconstruction. 5-min depth x 12 = mm/h.
        edges=(0:5:60)';
        p=rainProfile([edges(1:end-1),edges(2:end),12*v(:,i),12*v(:,i)]);
        model(i)=rainDepth(p,0,3600);
    end
    err=model-y; ok=isfinite(err);
    label=repmat("MISSING",size(h)); label(ok)="FAIL";
    label(ok & abs(err)<=settings.tolerance_mm)="PASS";
    peak=max(v,[],1)'*12; peak(count<12)=NaN;
    pairs=[pairs;table(repmat(id,size(h)),string(t),count,model,y,err,peak,label,...
        'VariableNames',{'WBAN','end_UTC','valid5min','reconstructed_mm','hourly_mm','error_mm','peak5min_mmph','status'})]; %#ok<AGROW>
    summary=[summary;table(id,lon,lat,sum(ok),sum(~ok),sum(label=="FAIL"),sum(model(ok)),sum(y(ok)),...
        max([NaN;abs(err(ok))],[],'omitnan'),mean(abs(err(ok))),max([NaN;w],[],'omitnan')*12,...
        'VariableNames',{'WBAN','longitude','latitude','validHours','missingHours','failedHours',...
        'matched5minSum_mm','matchedHourlySum_mm','maxAbs_mm','MAE_mm','peak5min_mmph'})]; %#ok<AGROW>
end
end

function [values,lon,lat]=observations(folder,src,product,id,start,nHours)
short=product=="subhourly01"; dt=60-55*short;
values=nan(nHours*60/dt,1); found=false;
for j=find(src.product==product)'
    [~,stem,ext]=fileparts(src.url(j));
    path=fullfile(folder,stem+ext);
    assert(strcmpi(shaRain(path),src.subsetHash(j)),'Rain:Checksum','Source extract changed.');
    rows=char(readlines(path,'EmptyLineRule','skip','WhitespaceRule','preserve'));
    if str2double(rows(1,1:5))~=id, continue; end
    assert(~found && all(str2double(string(rows(:,1:5)))==id),'Rain:Site','Duplicate or mixed site.');
    found=true;
    date=datetime(string(rows(:,7:19)),'InputFormat','yyyyMMdd HHmm','TimeZone','UTC');
    k=minutes(date-start)/dt;
    assert(numel(unique(k))==numel(k) && all(k==floor(k) & k>0 & k<=numel(values)),...
        'Rain:Stamp','Duplicate, off-grid or invalid end stamp.');
    x=str2double(string(rows(:,42:48))); y=str2double(string(rows(:,50:56)));
    lon=x(1); lat=y(1);
    assert(all(x==lon & y==lat) && abs(lon)<=180 && abs(lat)<=90,'Rain:Site','Bad coordinates.');
    if short, cols=66:72; else, cols=90:96; end
    obs=str2double(string(rows(:,cols))); obs(obs<0 | ~isfinite(obs))=NaN;
    values(k)=obs;
end
assert(found,'Rain:Station','No matching WBAN station.');
end
