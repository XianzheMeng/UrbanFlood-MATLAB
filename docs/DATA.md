# 数据与许可说明

本项目的原创程序代码采用 [MIT 许可](../LICENSE)。[研究报告（Word 公开版）](UrbanFlood.docx)、README 中的论文图文及原有 PDF 供阅读和引用，未按 MIT 授权。引用时请注明报告题名《等雨量条件下城市内涝与人员动态疏散研究》、仓库地址及所用提交。第三方资料保留原有权利和使用条件。

## 模拟数据与模型

- `config/` 保存参数与种子。`reports/` 中的 MAT、JSON 和 CSV 用于启动、校验模型输入、复算表格和绘图。文件夹名中的时间戳用于匹配固定输入。测试中的人员编号属于虚拟居民。
- `paper/data/` 保存情景和策略试验结果。`supplement/data/` 保存轨迹汇总，逐次运行生成的中间文件不随仓库分发。
- TinyGPT 使用[项目生成的中文教学语料](../tinygpt/DATA.md)。本地查询加载 `reports/intent/query.mat`，续写加载 `reports/phase11/` 下主模型的 `final.mat`。项目生成的教学数据和模型随程序提供，可用于复现实验。
- 仓库包含运行示例和复核报告所需的存档。没有打包历次训练的所有中间权重、逐次试验日志和历史图件。针对单次完整试验输出的 `verify_*` 函数应配合相应的 `run_*` 结果使用。重新训练产生的权重不会自动替换默认演示模型。

## 局部观测对照

| 文件 | 来源与用途 |
| --- | --- |
| [降雨数据清单](../data/rain_obs/utc72/sources.csv) | NOAA USCRN 的两个 Asheville 站点，记录含下载地址、时间分辨率与校验值。[提取脚本](../data/rain_obs/extract.ps1)按 UTC 截取观测窗口。 |
| [水槽](../data/flume/kirstetter.csv) | [Kirstetter 等，表 II](https://arxiv.org/abs/1609.04711) 中的坡面降雨试验，用于对照径流过程。 |
| [井口](../data/drain/rubinato_S1.csv) | [Rubinato 等，井口交换试验](https://publications.aston.ac.uk/id/eprint/47123/) 的水深与流量观测。实验装置和虚拟城区的格栅几何不同。 |
| [道路](../data/road/README.md) | Pregnolato 等对公开视频的水深、车速估计，仅用于量纲和原文拟合复算。 |
| [行走速度](../data/people/README.md) | Li 等的七档水深和步速均值，交替取拟合点与检查点。 |

文献条目见[报告末尾](../README.md#references)。各项对照的对象、单位和限制应与相应实验一起引用。公开资料的数值摘录不构成对原文、原图或原始数据库的再许可。

