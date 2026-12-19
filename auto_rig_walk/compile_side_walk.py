from pathlib import Path
import zipfile

BASE = Path(__file__).resolve().parent
OUT = BASE / 'side_code'
template = (OUT/'index.template.html').read_text(encoding='utf-8')
for key, name in [('__ASSETS__', 'assets.js'), ('__WALKER__', 'side-walk.js'), ('__APP__', 'app.js')]:
    template = template.replace(key, (OUT/name).read_text(encoding='utf-8').replace('</script', '<\\/script'))
(OUT/'index.html').write_text(template, encoding='utf-8')
(OUT/'README.md').write_text('''# 侧面走路代码

双击 `index.html` 即可运行。图片图层、关节计算和控制代码已内嵌；不需要服务器、npm 或其他库。

- `side-walk.js`：可复用的 `SideWalker` 类，包含脚步轨迹、两节腿 IK、摆臂、图层绘制与角色移动。
- `assets.js`：图层图片数据与关节坐标。
- `rig.json`：便于查看和编辑的关节、图层坐标参考。运行时读取 `assets.js`，改动关节后需同步到其中的对应字段。
- `app.js`：演示页的控制逻辑。
- `parts/`：身体、上臂、前臂、大腿、小腿、鞋的透明 PNG。
- `source.png`：你提供的原始侧面角色图片。
- `index.template.html`：页面模板。改动 JS 后，更新 `index.html` 内的对应脚本，或在模板中换成 `<script src="assets.js"></script>`、`<script src="side-walk.js"></script>`、`<script src="app.js"></script>`。

```js
const walker = new SideWalker(canvas, SIDE_WALK_ASSETS, {
  direction: 'left', // 可设为 'right'
  travel: true,     // false 为固定位置的步态预览
  cycle: 1.2,       // 两次迈步为一轮，单位秒
  stride: 80,      // 原图坐标中的步幅
  stepHeight: 30,
  scale: 0.72
});
await walker.ready;
walker.start();
walker.pause();
walker.resume();
walker.setOptions({ playbackRate: 1.5, skeleton: true });
walker.seek(0.3); // 查看指定时刻的步态
walker.stop();
```

动画由 JavaScript 在 Canvas 中实时绘制。支撑期脚在角色局部坐标中向后移动，以抵消身体前进；摆动期抬起并向前送出。两条腿使用同一膝盖弯曲方向，近侧与远侧相差半轮。脚底支撑时保持平放。

图片来自同一张侧面素材。为让图层移动，近侧手臂下面的少量服装区域用同色布料补齐；远侧大腿复用近侧裤腿并压暗颜色。这是可编辑的二维图层骨架，关节位置与原图自动绑骨文件独立。

已在浏览器中检查连续行走、方向切换、调速、暂停、骨骼显示和逐帧查看。对界面允许的步幅与抬脚高度组合检查了关节可达范围，腿部没有触发长度限制；支撑期脚的位置与角色移动相互抵消。
''', encoding='utf-8')
archive = BASE/'冒险家-侧面走路代码.zip'
with zipfile.ZipFile(archive, 'w', compression=zipfile.ZIP_DEFLATED) as z:
    for f in sorted(OUT.rglob('*')):
        if f.is_file():
            z.write(f, Path('冒险家-侧面走路代码')/f.relative_to(OUT))
print('Standalone HTML and code package ready', flush=True)
