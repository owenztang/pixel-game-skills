# 像素小游戏技能库 · Pixel Game Skills

把技能所在的目录交给能读你游戏工程的 Agent，从 `SKILL.md` 开始。技能给它可复制的实现、选型条件和验收方法。

## 在自己的游戏里下雨

复制这段给 Agent，可以把「雨夜」换成你要的天气：

> 读 https://github.com/15029035790/pixel-game-skills/tree/main/skills/game-2d-rain 的 SKILL.md。先跑一下我的游戏，在一个现有关卡里加雨夜。用我的场景、水域和相机，接上落水涟漪。固定横视角的大湖可以参考六档 Godot 示例。最后留下同一机位的开关截图和复跑命令。

| 项目条件 | 可以直接用的东西 |
| --- | --- |
| Web Canvas 2D | [雨丝、水洼涟漪和踩水](skills/game-2d-rain/references/canvas.md) |
| Godot 4 移动相机或俯视水洼 | [雨丝、水洼涟漪和踩水](skills/game-2d-rain/references/godot.md) |
| Godot 4 固定横视角和湖面 | [雨夜、雷雨、飘雪、流云映月、极光、流星雨](skills/game-2d-rain/references/godot-weather.md) |

[打开 SKILL.md](skills/game-2d-rain/SKILL.md) · [Godot 示例工程](skills/game-2d-rain/assets/godot-weather)

技能放在 `skills/<skill-name>/`。每项能力的适用条件和验证环境写在对应说明里。
