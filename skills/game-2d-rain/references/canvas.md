# Canvas 2D 接入

先找现成的关卡渲染和相机，复制 [rain.mjs](../assets/canvas/rain.mjs) 到项目自己的效果模块。Canvas 2D 使用原生 Path2D，无外部依赖。使用案例只需要世界雨线时，省略水域和脚步接线。

## 接点和坐标

1. 关卡载入时实例化。每块多边形采用世界坐标的 `[x,y]` 顶点。复用现有不交叠的水域轮廓，从 tilemap 派生时保持单一所有者。改变关卡或修改边界时调用 `setWater(newPolygons)`。
2. 每帧由现有渲染器完成相机平移、zoom 和 DPR 后调用。传入当前**可视世界范围** `{x,y,w,h}`，以世界单位表示。传现有模拟时钟的秒数。暂停由原玩法处理。场景回放如果重置时钟，同时重建或重置水域以清理脚步历史。
3. 雨线建议画在地面与关键角色之间。水纹画在现有水面上，HUD/预警使用自己的更高层。遮罩已由模块以水域边界裁切。默认布景倾斜角约为横移 0.18 倍纵移，足迹按俯视椭圆绘制。

```js
import { createRain } from './rain.mjs';

// 水域和时间均取自目标项目。
const rain = createRain({ seed: levelSeed, water: puddlePolygons });

// 放到已有绘制顺序里。此处 context 已在世界坐标。
rain.drawWater(context, cameraWorldRect, clockSeconds, { intensity, reduced });
rain.drawAir(context, cameraWorldRect, clockSeconds, { intensity, reduced });

// 放在已有脚步事件回调里。
if (rain.footstep(worldX, worldY, clockSeconds)) {
  playWetFootstepIfRequested();
}
```

`intensity` 为 0–1。0 停止环境雨和雨滴落点，脚步仍按水域判定。`reduced` 降低雨线和水纹数量。纯装饰的固定镜头可以传 `space: 'screen'` 给 `drawAir`，它仍以传入的相机世界矩形作为视口原点。只在暂停特效的用户设置下从渲染层跳过所有效果。积水颜色、湿边、音频、移速和碰撞属于宿主项目。临时需要水域查询可用 `isWet(x,y)`，生产逻辑优先沿用已有材质判定。

## 调到实际尺寸

在目标真实实尺调一次。雨线和水纹都跟世界缩放，先结合相机 zoom 和项目单位调雨丝长度、速度、格距与环形半径。极小水面或很低的雨量，落点数量取整后可能为零。该水面必须显示落点时，检查预采样结果，在这一档给它保留一个落点。若用倾斜相机或横版镜头，按实际地面投影调整水纹形状。若雨点比角色和提示显眼，优先收暗或稀疏前层。需要屋檐阻雨时，从现有遮蔽数据筛选或裁切雨层与接触反馈。

使用页面实际进入关卡后的测试，核对相机平移、跨岸、开关与低特效档。模板已在 WebKit 宿主场景验证主接口和像素结果。目标设备的渲染和素材验证由这次接入完成。
