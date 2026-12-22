function out=run_tiny
%RUN_TINY Fixed-budget experiment. No network, pretraining or toolboxes.
root=fileparts(mfilename('fullpath'));old=path;restore=onCleanup(@()path(old));
addpath(genpath(fullfile(root,'tinygpt')),fullfile(root,'src','hydrology'));
id="T11_"+string(datetime('now','Format','yyyyMMdd_HHmmss_SSS'));
out=fullfile(root,'reports','phase11',id);[ok,~,flag]=mkdir(out);assert(ok&&isempty(flag));disp(out)
copyfile(fullfile(root,'config','tiny.json'),out);f=fullfile(out,'tiny.json');c=jsondecode(fileread(f));
D=tinyCorpus(c);order=tinyOrder(c,D);T=tinyChecks(c,D);
writetable(T,fullfile(out,'gradients.csv'));writetable(D.raw,fullfile(out,'corpus.csv'),'Encoding','UTF-8');
save(fullfile(out,'data.mat'),'D','order','-v7');
meta=struct('run',id,'release',c.release,'machine',computer,'cpu',getenv('PROCESSOR_IDENTIFIER'),...
    'threads',maxNumCompThreads,'version',version,'configHash',shaRain(f),'corpusHash',shaRain(fullfile(out,'corpus.csv')),...
    'vocabSize',D.V,'source',"original synthetic teaching text",'device',"CPU double");
fid=fopen(fullfile(out,'run.json'),'w','n','UTF-8');fprintf(fid,'%s',jsonencode(meta));fclose(fid);
R=table;
for seed=c.seeds(:)'
    for d=[c.primary setdiff(c.widths(:)',c.primary) -c.primary]
        row=tinyTrain(out,c,D,order,abs(d),seed,d<0);
        R=[R;row]; %#ok<AGROW>
        writetable(R,fullfile(out,'training.csv'));
    end
end
end
