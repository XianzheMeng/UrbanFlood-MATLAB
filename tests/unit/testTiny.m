function tests=testTiny
tests=functiontests(localfunctions);
end
function setupOnce(t)
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));
t.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root,'tinygpt'),'IncludingSubfolders',true));
c=jsondecode(fileread(fullfile(root,'config','tiny.json')));D=tinyCorpus(c);
t.TestData=struct('c',c,'D',D,'P',tinyInit(c,D.V,16,12345));
end
function testGroups(t)
d=t.TestData.D;verifyEqual(t,[numel(d.train) numel(d.validation) numel(d.test)],[512 64 64]);
verifyEmpty(t,intersect(d.raw.event(d.train),d.raw.event(d.validation)));
verifyEmpty(t,intersect(d.raw.event(d.test),d.raw.event([d.train;d.validation])));
verifyEqual(t,height(d.raw),numel(unique(d.raw.text)));
end
function testVocabulary(t)
d=t.TestData.D;v=unique(char(join(d.raw.text(d.train),"")),'sorted');
verifyEqual(t,d.vocab,v);verifyEqual(t,tinyEncode(d,"Ω"),d.unk);
for i=[1 123 640]
    x=d.X(:,i);verifyEqual(t,string(v(x(x>4)-4)),d.raw.text(i));
end
end
function testBudget(t)
s=t.TestData;o=tinyOrder(s.c,s.D);verifyEqual(t,o,tinyOrder(s.c,s.D));
verifyEqual(t,sort(o(:)),repelem(s.D.train,s.c.epochs));verifyEqual(t,size(o),[8 384]);
end
function testDerivative(t)
T=tinyGradCheck(t.TestData.c);verifyEqual(t,height(T),42);
verifyLessThan(t,max(T.error),t.TestData.c.gradientTolerance);
end
function testCausality(t)
s=t.TestData;[~,~,a]=tinyNet(s.P,[2;5;6;7],[],s.c,false);
[~,~,b]=tinyNet(s.P,[2;5;6;20],[],s.c,false);
verifyEqual(t,a.logits(:,1:3),b.logits(:,1:3),'AbsTol',1e-12);
verifyEqual(t,sum(a.attention,2),ones(4,1,4),'AbsTol',1e-12);
verifyEqual(t,triu(a.attention(:,:,3),1),zeros(4));
end
function testDiagonal(t)
s=t.TestData;s.c.diagonal=true;[~,~,a]=tinyNet(s.P,[2;5;6],[],s.c,false);
verifyEqual(t,a.attention,repmat(eye(3),1,1,4));
end
function testPad(t)
s=t.TestData;[x,y]=tinyBatch(s.D,1:2);
[k,g]=tinyNet(s.P,x,y,s.c,true);[l,h]=tinyNet(s.P,[x;1 1],[y;1 1],s.c,true);
verifyEqual(t,k,l,'AbsTol',1e-12);verifyEqual(t,g.token,h.token,'AbsTol',1e-11);
end
function testBatchIsolation(t)
s=t.TestData;[x,y]=tinyBatch(s.D,1:4);[~,~,a]=tinyNet(s.P,x,y,s.c,false);
[~,~,b]=tinyNet(s.P,x(:,1),y(:,1),s.c,false);
verifyEqual(t,b.logits,a.logits(:,1:size(x,1)),'AbsTol',1e-11);
end
function testUniform(t)
s=t.TestData;s.P.read(:)=0;r=tinyEval(s.P,s.D,s.D.validation,s.c);
verifyEqual(t,r(2),s.D.V,'AbsTol',1e-10);
end
function testClipping(t)
s=t.TestData;[x,y]=tinyBatch(s.D,1:4);s.c.clip=.001;
[~,a,r]=tinyStep(s.P,[],x,y,s.c,384);verifyEqual(t,a.t,1);
verifyEqual(t,r(3)*r(4),s.c.clip,'AbsTol',1e-12);
end
function testOverfit(t)
s=t.TestData;[x,y]=tinyBatch(s.D,1:4);p=s.P;A=[];
for j=1:35,[p,A]=tinyStep(p,A,x,y,s.c,384);end
verifyLessThan(t,tinyNet(p,x,y,s.c,false),tinyNet(s.P,x,y,s.c,false));
end
function testRandomIsolation(t)
s=t.TestData;r=rng;[a,u]=tinyGenerate(s.P,s.D,s.c,"模拟",.8,34,12);
[b,v]=tinyGenerate(s.P,s.D,s.c,"模拟",.8,34,12);
verifyEqual(t,a,b);verifyEqual(t,u,v);verifyEqual(t,rng,r);
end
function testOutputLength(t)
s=t.TestData;[txt,ids]=tinyGenerate(s.P,s.D,s.c,"模拟",1,73,72);
verifyEqual(t,tinyEncode(s.D,txt),ids);verifyLessThanOrEqual(t,numel(ids),72);verifyTrue(t,all(ids>4));
end
function testParameterCount(t)
s=t.TestData;d=16;v=s.D.V;c=s.c;
n=2*d*v+c.context*d+c.layers*(4+2*c.expansion)*d^2+2*(2*c.layers+1)*d;
verifyEqual(t,sum(structfun(@numel,s.P)),n);
end
function testBigram(t)
s=t.TestData;r=tinyBigram(s.D,s.D.test);verifyTrue(t,r(1)>0&&r(2)>1&&r(3)<=1);
verifyEqual(t,r(4),nnz(s.D.Y(:,s.D.test)~=1));
end

