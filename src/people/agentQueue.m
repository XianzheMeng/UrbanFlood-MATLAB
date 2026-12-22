function admitted=agentQueue(edge,since,tie,slots)
%AGENTQUEUE Shared bidirectional entry FIFO. Randomized fixed tie keys only.
admitted=false(size(edge)); ids=find(edge>0);
if isempty(ids),return;end
[~,order]=sortrows([edge(ids),since(ids),tie(ids)],[1 2 3]);
ids=ids(order); e=edge(ids); rank=(1:numel(ids))';
first=cummax(rank.*[true;diff(e)~=0]);
admitted(ids)=rank-first+1<=reshape(slots(e),[],1);
end
