# Godot 4 接入

把 [rain_2d.gd](../assets/godot/rain_2d.gd) 复制到目标工程，挂到一处关卡的世界 `Node2D`。用目标场景的一般启动路径，继承当前渲染器、暂停和输入。模板在 Godot 4.7.2 Compatibility 下验证。已有旧版 Godot 时按该项目版本核查粒子属性及裁切支持，再决定复用或适配。 [GPUParticles2D](https://docs.godotengine.org/en/stable/classes/class_gpuparticles2d.html) · [CanvasItem 裁切](https://docs.godotengine.org/en/stable/classes/class_canvasitem.html#class-canvasitem-property-clip-children)

## 节点和接线

1. 雨节点挂在主世界，保持稳定的全局变换。让节点在地面之后绘制，把 `background_z` 排在可能挡住雨的对象后面。单独配置 `foreground_z`，使近雨在角色附近可见又盖不到 HUD、关键预警或交互提示。HUD 若用 CanvasLayer，沿用其既有层级。低特效档停掉近雨。
2. 在 Inspector 的 `water_shapes` 中填已有 `Polygon2D` 或 `CollisionPolygon2D` 节点相对于雨节点的路径。每个水域采用一个不交叠的轮廓。节点带偏移、位置或缩放时，模板会把点转换到雨节点局部空间。水域变化后调用 `rebuild_water()`。水域本身若使用着色器或 tilemap，使用同一数据源派生轮廓，沿用原贴图或材质。
3. `follow_camera` 默认启用，发射区跟着活动相机，已经生成的粒子在全局空间里模拟。固定地区雨可关掉它，将节点放在地区中心，并把 `emission_area` 设为世界尺寸。此模板按不旋转的通用 2D 相机估计可视区域，旋转、分屏和屋檐由项目现有场景处理。
4. 由天气或场景接线调用 `set_weather(amount, low_fx)`，雨量范围 0–1。脚步事件调用 `footstep(global_position)`，返回 true 时可以播放现有踩水声。0 停止落雨，水域内的脚步反馈仍有效。移速和碰撞继续由游戏现有地表逻辑处理。
5. 使用已有音频总线，环境雨声、脚步、战斗和 UI 各自调音量。过门槛的渐变或室外雨仍可见等需求，可以沿用现有区域或曝光信息。

```gdscript
# 如通过代码创建雨节点，先设置相对于该雨节点的类型化路径数组。
# rain.water_shapes.assign([NodePath("../Pond")])

# 场景启用室外细雨，同时传入已有可访问性设置。
$World/Rain.set_weather(0.60, accessibility.low_fx)

# 绑定到已存在的步态/脚底事件。
if $World/Rain.footstep(actor.global_position):
    terrain_audio.play_wet_step()
```

## 调参和验收

世界单位不同，先按相机 zoom 调粒子速度、雨丝长度和水纹大小，再调发射区域与密度。极小水面或很低的雨量，落点数量取整后可能为零。裁切节点有引擎的绘制约束，避免把水纹再套进嵌套的裁切节点。遇到不可见时用目标渲染器核对 Canvas 层级与遮罩。当前工程没有可用 GPU 2D 粒子时，可先用已有 CPU 粒子或程序化 2D 绘制保留空间和遮罩关系，再按预算验证。

从正常关卡走静立、平移、跨岸和关停四组动作。先出实尺画面，再看是否需要加干地水花。若宿主要导出 Web 或移动端，按实际导出包和目标渲染器复验。 [Godot Web 导出](https://docs.godotengine.org/en/stable/tutorials/platform/web/web_export.html)
