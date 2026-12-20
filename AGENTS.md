# 《余层》项目规则入口

本工程所有目录适用。用户确认的[全局系统与玩法规则](docs/gameplay-rules.md)统一规定人物、操作、UI、联机、关卡职责及例外。先读该页，再读[接手手册](docs/START-HERE.md)核对工程、可玩关卡和模式。旧排期、验收记录及历史设计不再发布全局指令。

**加入正式关卡默认同时交付单人和联机。** 原型阶段可先做单人，转正时按[正式关卡交付](docs/gameplay-rules.md#正式关卡交付)执行，不等用户再次提出联机。

## 按工作内容查阅

| 任务 | 对应文件 |
| --- | --- |
| 任何修改、分区、哈希、原工程合入及临时件清理 | [职责与变更流程](docs/code-ownership.md) |
| 人物、镜头、手电、HUD 迁移 | [迁移核查](docs/player-layer-inheritance.md)与[逐关盘点](docs/player-inheritance-inventory.md) |
| 单人真死亡、自动重试与恢复 | [单人检查点](docs/solo-checkpoints.md) |
| 世界观、关卡、实体、叙事、声画及界面文案 | [世界观与制作参考](docs/worldbuilding.md)与[线索核对](docs/clue-map.md) |
| 场景、美术、灯光与商业交付 | [美术专项标准](docs/art-delivery-standard.md) |
| 功能、性能、联网、打包与证据 | [统一验收清单](docs/campaign-quality-30.md)与[逐关状态](docs/campaign-audit-30.tsv) |

动手前写明本次文件范围，记录基线。任务只涉及文档时核对规则、引用、哈希和变更范围，保留原有游戏验收状态。涉及运行时改动时按接手手册隔离存档，从指定原工程的实际入口验证。
