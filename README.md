# 像素小游戏技能库 · Pixel Game Skills

面向 Web 和 Godot 的像素风小游戏开发。每个技能解决一个制作问题，附可移植实现、适用条件和目标游戏的验收步骤。

| 技能 | 用途 | 已验证环境 |
| --- | --- | --- |
| [game-2d-rain](skills/game-2d-rain/SKILL.md) | 给现有 2D 游戏接入世界坐标雨线、水洼涟漪和踩水反馈 | Canvas 2D / 桌面 WebKit 27.2，Godot 4.7.2 Compatibility |

## 怎么用

保留技能目录的结构，把整个目录交给能读取目标项目的 Agent。请它从 `SKILL.md` 开始。以雨景为例：

> 使用 `skills/game-2d-rain/SKILL.md`，在这个游戏的一处可玩关卡加入细雨和水洼涟漪。按现有相机和地表数据接入，用游戏的正常入口录制同走线对照。

## 以后新增技能和工具

技能放在 `skills/<skill-name>/`，其中 `SKILL.md` 是入口，按需附引擎模板、参考资料和验证方法。可独立运行的通用工具放在 `tools/<tool-name>/`，有实际工具时再建目录。每次新增或修订时，在索引记录适用条件和实际验证过的环境。
