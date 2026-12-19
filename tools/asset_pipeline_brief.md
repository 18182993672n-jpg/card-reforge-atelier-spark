# Asset & VFX Pipeline Brief (for Company Codex `gpt-6.2-sol` high)

仅允许创建/修改：`tools/export_pixelfx.mjs`、`tools/generate_pixel_assets.py`、`game/assets/vfx/`、`game/assets/dungeon/`、`game/assets/sprites/`（禁止触碰 `game/autoload/`、`game/scripts/`、`game/scenes/`、`game/data/`、`game/tests/`、`game/docs/`）。

## 任务 1：`tools/export_pixelfx.mjs`（Node.js 基于 `tools/external/pixelfx`）
1. 检查 `tools/external/pixelfx/src/fx` 实际存在的特效文件和 `tools/external/pixelfx/tools/render.mjs` 渲染流程。
2. 导出 10 套核心像素特效精灵图 PNG 到 `game/assets/vfx/<key>.png`，**必须在写 PNG 前把 premultiplied alpha 反预乘为 straight alpha**（当 `a > 0` 时 `r = min(255, round(r * 255 / a))` 同理 `g, b`），彻底消除 Godot 中半透明光晕变暗问题。
3. 生成 `game/assets/vfx/vfx_manifest.json`，结构严格为：
   ```json
   {
     "effects": {
       "<key>": {
         "sheet": "res://assets/vfx/<key>.png",
         "frame_w": 64,
         "frame_h": 64,
         "cols": 8,
         "rows": 2,
         "frames": 16,
         "fps": 16,
         "additive": true
       }
     }
   }
   ```
4. 必须精确包含以下 10 个 key：`burn`、`poison`、`freeze`、`shock`、`explosion`、`hit`、`crit`、`chest`、`coin`、`forge_glow`（对发光类特效如 burn/shock/explosion/crit/forge_glow 设 `additive: true`，其余可按视觉效果设 `true/false`）。

## 任务 2：`tools/generate_pixel_assets.py`（Python Pillow 生成统一暗暖奇幻 Hi-Bit 像素风素材）
色板必须贴合 `game/assets/ui/shop_bg.jpg` 与 `game/assets/monsters/forest_boss.png` 的**暗木 / 深石 / 森林青苔 / 暖火把金光**奇幻质感，禁止刺眼荧光绿、禁止模糊抗锯齿、透明底必须干干净净（建议用低分辨率逻辑像素画布精确绘制再 NEAREST 整数放大，确保像素边缘如刀刻般锐利）：
- **`game/assets/dungeon/`**：
  - `floor_0.png`, `floor_1.png`, `floor_2.png`, `floor_3.png`（32×32 暗石板+苔藓+落叶纹理四变体，无缝平铺感）
  - `wall_top.png`, `wall_face.png`（32×32 古老雕刻石墙顶面与立面，带微苔藓与裂纹）
  - `door_locked.png`, `door_open.png`（48×48 红符文封印石门 / 暖金光开启拱门）
  - `crate.png`（32×32 暗木铁箍地牢木箱掩体）
  - `chest_closed.png`, `chest_open.png`（48×48 鎏金镶边暗木宝箱关/开）
  - `shrine.png`（48×48 发光翡翠符文森林古祭坛）
  - `portal.png`（64×64 蓝金旋涡魔法传送门，呼应店铺左上角传送门）
- **`game/assets/sprites/`**：
  - `slime_0.png`, `slime_1.png`（48×48 暗暖 Hi-Bit 像素苔藓森林史莱姆 2 帧弹跳动画，清晰深色描边+头顶小蘑菇/嫩叶+高光）
  - `spore_0.png`, `spore_1.png`（48×48 暗暖 Hi-Bit 像素发光蘑菇孢子射手 2 帧飘浮动画）
  - `turret.png`（48×48 违章建筑词条召唤的像素木铁弩炮箭塔）
  - `capybara.png`（48×48 卡皮巴拉词条变身的高比特像素卡皮巴拉，头顶可放一颗小橘子）
  - `proj_player.png`, `proj_fire.png`, `proj_ice.png`, `proj_poison.png`, `proj_shock.png`, `proj_enemy.png`（16×16 锐利像素魔法弹幕，深色外轮廓+明亮内核）

## 验收要求
- 亲自运行 `node tools/export_pixelfx.mjs` 和 `python tools/generate_pixel_assets.py`；
- 校验全部 10 个 VFX PNG + `vfx_manifest.json` + 13 个地牢 PNG + 12 个精灵 PNG 均真实存在、尺寸正确、非全透明，然后简明汇报产出统计。
