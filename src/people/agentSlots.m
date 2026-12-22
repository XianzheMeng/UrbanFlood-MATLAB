function slots=agentSlots(cap,dt,offset)
%AGENTSLOTS Share whole minute slots over substeps, no unused credit.
% cap in persons/min. dt and offset in seconds. Left-closed minute bucket.
assert(dt>0 && mod(60,dt)==0 && offset>=0 && offset+dt<=60 && all(cap>=0));
m=floor(cap);
slots=floor(m*(offset+dt)/60)-floor(m*offset/60);
end
