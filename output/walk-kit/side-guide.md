# 侧面走路动画

解压后双击 `side.html`。图片在浏览器里处理。

- **连续走路**可试走红围巾冒险家和白帽骑士。默认在舞台上横移，一轮走两步，约 1.08 秒。切换到「原地」可定点观察脚底和手臂，点「站立」可查看待机姿势。
- **原始分镜**保留白帽骑士的七张原图姿势供逐张查看。第 7 帧是结束站姿，连续走路不会播放它。
- **单图生成**可直接用骑士的第一帧试走。换角色时点击「上传侧视图」，选择一张站立侧面全身图。支持透明 PNG、JPG 和 WebP，纯色背景会尝试自动移除。图片朝右时先把「原图朝向」选成「朝右」，舞台上的「方向」可独立设置。
- **调整步态**可改变步幅和腿部取图范围。右侧编辑图使用朝左坐标，把腿部、鞋底和手臂标记放到靠近镜头的一侧。脚尖和脚跟标记放在鞋底沿上。有持物、持杖或固定姿势时，可以关掉近侧手臂摆动。长披风与腿贴得很紧时，可以缩小腿部取图范围。

脚跟触地后，鞋底滚到脚掌承重，髋部随之下沉。鞋尖离地后，脚踝沿弧线前摆，靴子绕着脚踝转向下一次落脚。靴子越长，蹬地时的旋转越小。横移距离与步态同步，鞋底支撑的位置随滚动在地面上交接。肩带动上臂，前臂稍后跟上。红围巾冒险家示例已配置双臂交替摆动。

单图生成会复用可见鞋靴补出远侧腿，被手臂盖住的少量衣料也会近似补全。完全被长裙遮住的鞋靴需要用额外素材补足。

## 透明图集

- **平滑图集**为 5 × 5 格。从左到右、从上到下读取。第 1 格是站姿，第 2 到 25 格是同一个周期内依次采样的 24 张走路帧。
- **关键姿势图**为横排 7 格。第 1 格是站姿，第 2 到 7 格是同一周期里两只脚各自的落脚、承重、收腿。加载新版关键姿势图时指定 `SideWalk.fromSheet(sheet, { storyboard: false })`。
- **原分镜帧图**为横排 7 格，保留原始姿势顺序。使用旧版 7 格帧图或原分镜时，`SideWalk.fromSheet()` 默认以第 2 到 6 格作走路帧。

两个格式的单格高度都是 512 像素，脚下锚点在格子水平中央，距顶部 466 像素。导出的角色朝左，游戏里可以镜像向右。

## 接进网页游戏

复制 `walk.js` 和 `side-walk.js` 到游戏目录并按顺序加载。下面的代码通过同站点的本地游戏预览读取已经导出的帧图。`SideWalk.fromSheet()` 会按高度识别七格横排或平滑图集。

```html
<script src="./walk.js"></script>
<script src="./side-walk.js"></script>
```

```js
// 在游戏的异步初始化函数中运行。
const sheet = new Image();
sheet.src = './角色-侧面走路-平滑25格.png';
await sheet.decode();
// 替换为这张图集对应的每轮位移（单位为图集像素）。
const { animator } = SideWalk.fromSheet(sheet, { cycleDistance: 148.12 });

const player = { x: 320, y: 300, scale: 0.5, time: 0, view: 'side', direction: 'left', walking: false };

function updateAndDrawPlayer(ctx, dt, input) {
  // dt 为秒。input 取 left、right 或空值。
  player.walking = input === 'left' || input === 'right';
  if (player.walking) {
    player.direction = input;
    player.x += animator.displacement(dt, player).x;
    player.time += dt;
  } else {
    player.time = 0;
  }
  animator.draw(ctx, player);
}
```

需要在游戏中从单张图生成时，再加载 `front-walk.js` 中复用的图片读取和裁剪方法。初始化时生成一次，可以用 `rigAnimator` 直接按游戏刷新率绘制步态，或用缓存的 `animator` 播放 24 张帧图。可传入 `facing`、`swingArm`、`stride`、`legWidth` 和手动调整过的 `landmarks`。

```js
const image = await FrontWalk.loadImage('./我的角色侧视图.png');
const source = FrontWalk.prepareImage(image);
const { rigAnimator: animator, sheet, smoothSheet } = SideWalk.fromImage(source, { facing: 'left' });
const distancePerCycle = Math.abs(animator.displacement(animator.cycle, { view: 'side' }).x);
```

将导出按钮旁显示的每轮位移和角色图集一起保存。通过代码生成角色时，可以直接使用上面的 `distancePerCycle`。重新生成或调整步幅后，用对应的新值设置 `SideWalk.fromSheet(sheet, { cycleDistance })`，同步移动和脚步。`SideWalk.estimateLandmarks(source)` 接受裁剪后的朝左图片，返回的点用 0 到 1 的图片坐标保存。

如果需要手动拆分袖子和手套，可以用 `armOutline` 传入近侧手臂轮廓的 `[x, y]` 点数组。`farShoulder: { x, y }` 会在远侧肩位复用一份较暗的手臂并反相摆动。这两项都使用裁剪后、朝左图片的归一化坐标。
