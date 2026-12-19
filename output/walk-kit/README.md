# 正面与侧面走路动画

打开 `front.html` 可以播放原始正面分镜，或用一张站立正视图生成可导出的正面步态。接入方法见 `front-guide.md`。

打开 `side.html` 可以预览侧面连续走路、上传角色站姿并导出图集。接入方法见 `side-guide.md`。

解压后双击 `index.html`。页面会同时播放正面前进和侧面行走。可以切换移动或原地预览、改变侧面方向、调整速度、暂停和拖动进度。打开步态标记可以查看落脚点，侧面还能看到骨骼。页面可在本地浏览器直接运行。

| 文件 | 用途 |
| --- | --- |
| `walk.js` | 可复用的 Canvas 2D 动画代码，负责步态、关节、角色绘制和每次更新的移动距离 |
| `characters/adventurer/rig.js` | 冒险家的关节、图块位置和步态参数 |
| `characters/adventurer/atlas.png` | 两个视角的透明图集，含站立图及拆分后的身体、袖子、手臂、裤腿和靴子 |
| `characters/adventurer/front-walk.png` | 正面关键姿势与过渡图块，播放顺序和落脚锚点在角色配置中 |
| `index.html`、`demo.js`、`style.css` | 双视角演示和播放控制 |

## 接到网页游戏

先从游戏页面加载这两份脚本。下面假设游戏页面与 `walk-kit` 文件夹位于同一目录。

```html
<script src="./walk-kit/walk.js"></script>
<script src="./walk-kit/characters/adventurer/rig.js"></script>
```

在游戏的异步初始化代码中加载角色，然后从游戏循环调用更新与绘制函数。示例用秒作为时间单位，向下走显示正面，左右移动显示侧面。

```js
const rigURL = new URL('./walk-kit/characters/adventurer/rig.js', document.baseURI);
const animator = await WalkAnimator.load(adventurerRig, rigURL);
const player = { x: 260, y: 320, scale: 0.45, time: 0, view: 'front', direction: 'left', walking: false };

function updatePlayer(dt, input) {
  // 从方向键或摇杆得到 down、left、right，松开时传 null。
  player.walking = Boolean(input);
  if (!player.walking) {
    player.time = 0;
    return;
  }
  player.view = input === 'down' ? 'front' : 'side';
  if (player.view === 'side') player.direction = input;

  const movement = animator.displacement(dt, player);
  player.x += movement.x;
  player.y += movement.y;
  player.time += dt;
}

function drawPlayer(ctx) {
  animator.draw(ctx, player);
}
```

`x`、`y` 是脚下的落地锚点。游戏可以自行处理地图、碰撞、镜头和绘制顺序。`displacement()` 给出的位移与默认步幅匹配。改变播放速度时，用相同的时间倍率推进 `time` 和位移。原地循环只推进 `time` 即可。传入 `walking: false` 时绘制站立图，传入 `skeleton: true` 可查看步态标记。

## 换成新角色

1. 从新角色的正面图和左侧面图拆出透明图层。准备躯干、两条手臂、两条腿及站立图。每条手臂有上臂和前臂两层，每条腿有大腿、小腿和靴子三层。衣摆留在躯干层，补出原图里被挡住、迈步时会露出来的部分。
2. 复制 `characters/adventurer/` 为新角色目录。把新图层排进透明 PNG 图集，图块间留出几个透明像素。更新 `rig.js` 中的图块矩形、摆回原图时的左上角坐标和关节坐标。给配置换一个独立的全局变量名。
3. 填写正面和侧面各自的步幅与抬脚高度。在 `index.html` 里把角色脚本的 `src` 和 `data-asset` 指向新配置，即可在原页面预览，打开骨骼检查关节位置。

正面有单独的逐帧素材时，可以在 `views.front.sequence` 填入图集文件名、参考高度、每轮移动距离和帧数组。每帧包含图块矩形和相对落地锚点的偏移，也可以填写用于调试的落脚点 `contacts`。每轮移动距离使用原始角色图的像素单位。配置里省略 `sequence` 时，代码改用骨骼图层驱动正面走路。

| 配置项 | 填写方式 |
| --- | --- |
| `sprites.*.rect` 和 `offset` | 图集内的 `[x, y, 宽, 高]`，以及该图层回到原图时的 `[x, y]` |
| `views.*.origin` 和 `height` | 原图坐标中的落地点与全身高度 |
| `legs[].joints` 和 `sole` | 髋、膝、踝三个点，以及靴底的纵坐标。正面按画面左、右填写，侧面按远腿、近腿填写 |
| `legs[].heel` 和 `toe` | 侧面脚跟和脚尖的触地点。将 `motion.roll` 设为 `true` 可使用脚跟落地和脚尖蹬地 |
| `arms[].joints` 和 `behind` | 肩、肘、腕三个点，顺序与腿对应。`behind: true` 时画在躯干后方 |
| `motion` | `stride` 为步幅，`lift` 为抬脚高度，`settle` 为走路时的重心下沉量，单位是原图像素 |
| `cycle` 和 `stance` | 迈出两步的时长（秒）和每只脚的支撑期比例（0 到 1 之间） |

这次使用浏览器 Canvas 2D。冒险家侧面的远侧肢体及被挡住的衣料由已有图案补齐，向右行走使用侧面图层的镜像。更换人物时，可以沿用同一份 `walk.js`。
