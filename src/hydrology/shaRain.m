function hex=shaRain(file)
%SHARAIN SHA-256 of raw input bytes. Requires default MATLAB JVM.
fid=fopen(file,'rb'); assert(fid>=0,'Rain:IO','Cannot read %s',file);
closer=onCleanup(@()fclose(fid));
md=java.security.MessageDigest.getInstance('SHA-256');
md.update(fread(fid,Inf,'*int8'));
hex=lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
