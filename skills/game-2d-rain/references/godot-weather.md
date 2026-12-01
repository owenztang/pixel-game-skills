# Godot 4 固定横视角天气

[示例工程](../assets/godot-weather) · [Godot CanvasItem shader](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/canvas_item_shader.html)

![Godot 示例实录中的六个预设](godot-weather-demo.jpg)

## 先跑示例

用 Godot 4.7.2 Compatibility 打开 `assets/godot-weather/project.godot`，按 F5。也可以在仓库根目录运行：

```sh
godot --headless --editor --import --path skills/game-2d-rain/assets/godot-weather
godot --path skills/game-2d-rain/assets/godot-weather
```

| 键 | 画面 |
| --- | --- |
| 1 / 2 / 3 | 雨夜 / 雷雨 / 飘雪 |
| 4 / 5 / 6 | 流云映月 / 极光 / 流星雨 |
| E / R / M | 开关整套天气 / 落水涟漪 / 水面倒影 |
| T / 空格 | 雷雨手动闪电 / 暂停 |

## 接到已有项目

将示例里的 `weather/` 和 `addons/pixelfx_particles/` 复制到目标项目 `res://`。如果目标已装同名插件，先核对所需场景和版本，保留宿主现有依赖。使用示例自己的 Node2D 当作接线参考，宿主继续管理相机、地形和音频。

1. **背景和水线。** 给 `WeatherStage` 提供从左上角绘制的 16:9 背景纹理，设置 `waterline` 为水平岸线高度除以背景高度。默认逻辑尺寸 672×378，适合固定镜头。纹理含岸上地物和岸下水面区域，岸下由着色器重绘。放在低分辨率视口或同一逻辑坐标系里。
2. **遮挡。** 给 `sky_mask` 一张同构图黑白图，天空白，树和屋顶黑。天空层与地物分离时，直接沿用项目已有的遮罩。蓝色亮度估计只适合快速试固定图。选中云、极光或流星时，再启用独立的天空视口。
3. **雨和倒影。** 远近雨线分速度、长度、亮度。水面上的短雨滴、水花和涟漪共用一个落点。环的半径和扁率随远近变化。倒影在岸线以下翻转采样，并按深度减弱。俯视小水洼、弯岸和移动镜头从 [世界坐标雨景](godot.md) 开始，把水域多边形用于检测和裁切。
4. **声音。** `rain_sound` 可接宿主自己的无缝 WAV，雷声在样例内合成。雷闪之后留一点延迟再响雷声。宿主已有天气音轨时，可以在接入前把 `enable_audio` 设为 false。

```gdscript
const WeatherStage = preload("res://weather/stage.gd")

func install_on_fixed_view(bank: Texture2D, outdoor_mask: Texture2D) -> void:
    var weather := WeatherStage.new()
    weather.background = bank
    weather.sky_mask = outdoor_mask
    weather.waterline = 0.57
    add_child(weather)
    weather.play_weather("rain")
    weather.set_water_rings(true)
```

预设 ID 为 `rain`、`storm`、`snow`、`clouds`、`aurora`、`shooting-stars`。预设之外的挂接和参数调整用宿主已有的天气状态。大水面足够大才值得做地物倒影。场景内有敌人、目标或 UI 时，先检查粒子与闪电是否遮住主要信息。

## 在你的场景里验收

- 同机位、同分辨率录一段天气关和开。雨夜再关一次水纹，核对雨丝和倒影仍在。水花与圆环共用落点，岸上没有水纹。
- 触发闪电，核对岸上和倒影同步亮起。切雪后水面变冷，雨和落水水花退出。云和流星经过树梢时，看遮挡和倒影有没有破绽。
- 在目标渲染器和最小画面实尺下复验。示例是桌面 Godot 的固定镜头。Web Canvas 雨景走 [Canvas 接入](canvas.md)，Godot Web 或移动导出按宿主重新验证。

## 示例验证

在 macOS Apple M4 Pro 上用 Godot 4.7.2 Compatibility 从示例主场景加载六档预设，分别取了渲染截图。检查过数字键、整套天气、倒影、落水涟漪、暂停和手动闪电。三个天空效果分别装载对应原生场景。截图用了示例自带的背景和遮罩，复跑可直接打开主场景。

## 来源

例子里的天空原生场景来自 Patch 的 PixelFX 经 winkidney 移植的版本。只携带云、极光、流星及其资源依赖，保留 MIT 和 NOTICE。样例背景和遮罩为这个示例绘制。 [PixelFX 原版](https://github.com/patch-gg/pixelfx) · [Godot 移植固定版本](https://github.com/winkidney/pixelfx-godot/tree/88eeaaf3033987843265eb81f6061510c0dd664d) · [第三方许可证](../assets/godot-weather/addons/pixelfx_particles/LICENSE)

示例自身的接线代码、背景和遮罩按 [示例 LICENSE](../assets/godot-weather/LICENSE) 提供。第三方文件沿用自己的许可证和署名。
