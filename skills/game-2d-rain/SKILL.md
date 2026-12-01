---
name: game-2d-rain
description: 给现有 2D 游戏接入、调优或复刻雨景，包含随镜头移动的世界雨线、积水内的落点与涟漪、按需踩水反馈。Use to implement or diagnose in-game rain, wet ground, puddle ripples, or layered precipitation. Includes portable Canvas 2D and Godot 4 rain. For a fixed Godot lake view, also use for reflective water, thunderstorm, snow, clouds, aurora, and meteors.
---

# 给游戏接入 2D 雨景

交付目标是在现有游戏的正常入口里看到、操作并验证一处雨景。保留目标游戏的画风、玩法与发布路线。按用户要求接入所需层级，从已有相机、地图材质、时钟和音频系统复用数据。

## 找到接入点

读取目标游戏的一处可玩场景，定位以下四项：

- 相机坐标、游戏单位和实际输出像素，尤其是 zoom、DPR 与渲染顺序。
- 地表类型和水洼轮廓，脚下材质判定的现有入口。
- 世界更新和场景暂停、切换的所有者，以及特效开关或低特效档。
- 正常启动命令、最小目标视口和可重复走线。先留一段修前画面。

按目标选择起点。固定镜头纯氛围可以从薄屏幕层开始。移动镜头和地标关系明显时用世界坐标主雨层。需要让雨「落到地上」时加局部水洼反馈。需要脚底交互时接已有脚步或材质事件。多材质水花、屋檐和持续潮湿另按需求接入。具体收益、成本与行业出处见 [选型](references/choices.md)。

## 在目标项目实施

- **Canvas 2D** 读取 [Canvas 接入](references/canvas.md)，可复制 [rain.mjs](assets/canvas/rain.mjs)。
- **Godot 4，移动相机或俯视水洼** 读取 [Godot 接入](references/godot.md)，可复制 [rain_2d.gd](assets/godot/rain_2d.gd)。
- **Godot 4，固定横视角和大水面** 读取 [六档天气和湖面倒影](references/godot-weather.md)。先用示例验证目标预设，再接宿主的背景、水线和天空遮罩。
- **其他 2D 引擎** 保持相同空间和数据合同。优先用引擎已有的粒子、材质、遮罩和音效节点。Unity 可从 [Unity Happy Harvest](https://discussions.unity.com/t/create-2d-special-effects-in-unity-with-the-vfx-graph-and-shader-graph/1646746) 的前后层和后层落地事件入手。

先把一处场景走通。背景雨可以是为可读性画出的雨线，局部落点单独预采样。先判落点是否合法，涟漪扩张时还要裁切。场景已有水面材质时沿用它。需要新增水面时，在原地图数据中先放一两块浅积水，让地纹透出，并由这份轮廓同时支撑渲染与检测。

天气停下时可保留积水和踩水。足迹来自真实跨岸或步态事件。若需要脚步而宿主没有事件，按实际移动距离累计，在跨入和走够一步时触发。静止时停止产出，出水时重置累计。先调落点明暗，再考虑增加密度或扩大覆盖。

## 验证和交付

走正常入口，在同种子、同时间、同视口及同走线下拍开关对照。素材尽量包含静止、平移、跨岸和一段正常玩法。用目标最小实尺检查雨纹落点、岸边裁切和前景遮挡。若接入踩水，复验干地无误触、入水才响应、出水恢复、停雨仍可踩水。播放有声时核对雨声、脚步与界面和玩法信号的优先级。只有做过的设备、性能或真人测试才记为已验证。

交付目标游戏中的实现、复跑方法、参数与取舍，以及可保存的原尺寸截图和原速对照。使用用户项目已有或许可明确的素材。项目的测试入口与证据格式优先。可按 [证据记录](references/evidence.md) 补充本轮结果。
