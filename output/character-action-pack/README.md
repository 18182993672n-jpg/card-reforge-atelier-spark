# 角色动作素材包

原图保存在 `master-still.png`。角色始终朝左。六个动作都复用原画的脸、发饰、长辫、衣服和腰间配件。制作时用原图纹理补齐了手臂和靴子抬起后露出的遮挡区域。原图没有清楚可辨的武器，攻击采用空手挥击。

| 动作 | 时长 | 播放 |
| --- | ---: | --- |
| idle 待机 | 1.80 秒 | 循环 |
| walk 行走 | 1.00 秒 | 循环 |
| run 奔跑 | 0.70 秒 | 循环 |
| attack 攻击 | 0.70 秒 | 单次 |
| jump 跳跃 | 0.90 秒 | 单次 |
| hurt 受伤 | 0.50 秒 | 单次 |

## Godot 4

用 Godot 4 打开 `godot/project.godot` 并运行演示。点击按钮或按 1–6 切换动作。

接入已有项目时，将 `godot/character_actions/` 复制到项目根目录，再把 `character_actions/hero.tscn` 拖进场景。节点原点就是脚底基准。可用 `play("walk")` 等方法切换动作，单次动作播放完会停在最后一帧。跳跃已包含相对脚底基准的腾空位移。若游戏的物理节点也会上移，注意避免重复叠加。

## Web

解压后直接打开 `web/index.html`。画面可切换浅色或深色背景，也可降速和拖动进度。网页预览用透明 PNG 图集，离线可用。

集成时保留 `web/clips/`，每个动作的 `animation.json` 提供图集位置、逐帧时长、循环标记和动作事件。`sprite-player.js` 提供 Canvas 绘制方法，`preview.js` 展示调用方式。每个动作另有透明 VP9 WebM 和可由着色器合成的双半幅 H.264 MP4。后者的左半幅是 RGB，右半幅储存透明度。

各动画共用 384 × 448 的画布和脚底锚点 (192, 416)。图集和 Godot 资源为原画风格，经线性采样。行走和奔跑原地播放，场景中的水平位移由游戏控制。

## 制作与检查

环境没有图生视频入口，动作源帧来自原图分层动画。使用 Agent Sprite Forge 的 Soft Matte Keyer、固定画布登记、循环接缝测量、单次变速及引擎导出。逐个检查了深浅背景上的姿势和边缘。选用原画风格，未做 hibit 像素化。

`qa/summary.json` 汇总了每个动作的时长、事件、循环接缝和去背结果。六个动作的抠像检查均为零不透明键色、零残留色块、零键色边溢出。待机和行走的自动边缘闪动指标高于仓库参考阈值，相关数据保留在各动作的 `matte.json` 中。

参考 [Agent Sprite Forge 的 video2dsprite](https://github.com/0x0funky/agent-sprite-forge/tree/25203d03900b46b444bdd72a75768c33d1895ad6/skills/video2dsprite)。
