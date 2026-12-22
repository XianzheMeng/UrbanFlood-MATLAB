function ids=tinyEncode(D,text)
%TINYENCODE UTF-16 units for a BMP-only vocabulary. Reserve 1:4 for controls.
[found,idx]=ismember(char(text),D.vocab);ids=idx+4;ids(~found)=D.unk;
end
