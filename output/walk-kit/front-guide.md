# 正面走路动画

解压后双击 `front.html`。页面在本地浏览器运行，选择的图片会在当前浏览器中处理。

- **原始分镜**播放参考图里的冒险家。点击「站立」看第 1 帧，走路时循环第 2 到 7 帧。分镜未标注帧时长，演示默认每帧 130 毫秒，每轮两步共 780 毫秒。
- **单图生成**用分镜第 1 帧试生成。点击「上传正视图」可以换成自己的 PNG、JPG 或 WebP。正面站立、双脚可见、透明背景的全身图效果最好。页面也会尝试移除与边缘相连的纯色背景。单图模式播放 24 张走路帧，其中 6 张是可逐帧查看的关键姿势。
- 生成后可以把腰部标记拖到裤腰中间，把两个鞋底标记放到各自的鞋底中央，再把手部标记拖到手腕。这里的左和右都按画面方向。系统会尝试识别明显抬高的手并默认保留其姿势，两个复选框可随时更改。
- **透明帧图**导出一张 7 格横排 PNG。**平滑图集**导出一张 5 × 5 网格 PNG，按从左到右、从上到下的顺序读取。两种图集的第 1 格是待机，其余格循环走路。每格等宽，高 512 像素，脚下锚点在格子水平中央、距顶部 466 像素。

单图模式分别移动腿脚与手臂，裙摆和披风外侧只随身体轻微起伏。脚掌抬起时会模拟鞋底朝前的透视，并以原图鞋底的颜色绘制露出的底面。落地后脚在画面中逐渐往后，直到重心换给另一只脚。长裙遮住双脚或四肢互相重叠时，效果取决于原图可见的细节，必要时可以微调标记或直接使用绘制好的走路分镜。

## 接进网页游戏

把 `walk.js` 和 `front-walk.js` 放到游戏中，按顺序加载。下面的例子通过游戏项目的网页预览加载同一站点的图片。在游戏初始化时生成一次图集，游戏循环中只更新位置、时间与绘制。游戏里的 Canvas 坐标向下表示朝正面前进。

```html
<script src="./walk.js"></script>
<script src="./front-walk.js"></script>
```

```js
// 在游戏的异步初始化函数内运行。
const image = await FrontWalk.loadImage('./我的角色.png');
const source = FrontWalk.prepareImage(image);
const { animator } = FrontWalk.fromImage(source);

const player = { x: 320, y: 260, time: 0, scale: 0.34, walking: false };

function updateAndDrawPlayer(ctx, dt, moveDown) {
  // dt 单位是秒。moveDown 可以来自键盘、手柄或触屏。
  player.walking = moveDown;
  if (moveDown) {
    const movement = animator.displacement(dt, player);
    player.y += movement.y;
    player.time += dt;
  } else {
    player.time = 0;
  }
  animator.draw(ctx, player);
}
```

使用已经导出的透明帧图或平滑图集时，将初始化换成 `FrontWalk.fromSheet()`，它会根据图集高度识别格式。可以传 `{ cycle: 0.90, cycleDistance: 58 }`，用秒设置循环时长，并用图集像素设置每轮移动距离。`fromImage()` 会根据腿长计算默认位移，可用 `animator.displacement(animator.cycle).y` 读出这个数值并存到角色配置中。

```js
const sheet = await FrontWalk.loadImage('./我的角色-正面走路-平滑25格.png');
const { animator } = FrontWalk.fromSheet(sheet);
```

单图生成可以为每个角色保存自己的标记。`FrontWalk.estimateLandmarks(source)` 返回 `waist`、`feet`、`hands` 和推荐的 `swinging`。标记点的 `{ x, y }` 取值为 0 到 1，相对于裁掉空白后的人物图。将标记传入 `FrontWalk.fromImage(source, { landmarks, swinging: [true, false] })`，例如让画面右手相对身体保持固定。返回值的 `sheet` 是 7 格图，`smoothSheet` 是 25 格图，`animator` 使用平滑图集播放。
