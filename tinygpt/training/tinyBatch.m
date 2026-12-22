function [X,Y]=tinyBatch(D,indices)
%TINYBATCH Trim only the all-padding suffix, never the independent examples.
n=max(sum(D.Y(:,indices)~=1,1));X=D.X(1:n,indices);Y=D.Y(1:n,indices);
end
