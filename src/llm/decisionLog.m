function decisionLog(file,x)
%DECISIONLOG Append a single UTF-8 JSON record. Fail closed on I/O errors.
payload=unicode2native([jsonencode(x) newline],'UTF-8');
fid=fopen(file,'ab');assert(fid>=0,'Decision:Log','Cannot open log.');
n=fwrite(fid,payload,'uint8');rc=fclose(fid);
assert(n==numel(payload)&&rc==0,'Decision:Log','Incomplete log.');
end
