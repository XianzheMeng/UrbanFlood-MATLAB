function s=open_decision(k)
%OPEN_DECISION Start a new, local, interactive session at minute k-1.
root=fileparts(mfilename('fullpath'));
for d=["people","evacuation","hydrology","optimization","llm"],addpath(fullfile(root,'src',d));end
if nargin==0,k=29;end
p=fullfile(root,'logs','decision');if ~isfolder(p),mkdir(p);end
s=DecisionSession(decisionInputs(root,k),tempname(p),"LOCAL");
disp("GPT 未配置 | MATLAB 规则分析 | S04 合成仿真 | 不可用于现场指挥");
disp(s.folder)
end
