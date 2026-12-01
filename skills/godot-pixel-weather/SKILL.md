---
name: godot-pixel-weather
description: 给 Godot 4 的固定镜头像素场景接入雨夜、雷雨、飘雪、流云映月、极光或流星雨，包含天气切换、水平湖面倒影和天空遮挡。Use for Godot 2D weather presets and reflective water in a fixed view. Includes a runnable Compatibility renderer sample.
---

# Godot 像素天气

从 [示例与接入说明](references/godot-weather.md) 选用户要的天气。在目标项目接入前，先确定正常入口、渲染器、镜头是否固定、是否有水平水线和天空遮罩。沿用目标游戏自己的背景、相机和音频管理。

- **雨夜、雷雨、飘雪。** 复用 [示例工程](assets/godot-weather) 的远近粒子、落水反馈或闪电。固定场景里，雨滴、水花和涟漪共用落点。闪电同时照亮岸上和反射。大湖用岸线翻转采样，近远水色和水波分开调。
- **流云映月、极光、流星雨。** 把天空效果放在地景后面。已有独立天空层就直接挂接。单张背景图用和背景同构图的遮罩。倒影里沿用同一个天空源。
- **边界。** 示例用 672×378 的固定横视角和水平水线。移动相机、俯视地图的局部积水需要世界坐标和水域形状。只接需要的部分。可见的闪电频率、粒子密度和覆盖按游戏画面调。

从目标游戏正常入口切换选中的预设，同机位留开关帧，检查岸线遮挡、天空与倒影对应、暂停恢复。记录目标渲染器、最小可读尺寸和复跑命令。示例的桌面验证与依赖许可见 [Godot 说明](references/godot-weather.md)。
