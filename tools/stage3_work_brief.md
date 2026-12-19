请严格注意：不要调用 PowerShell/CMD、shell 或 apply_patch，直接把以下全部 4 个完整高质量生产文件按 `===FILE: 相对路径===` 后接 Markdown 代码块的格式输出到最终回复中，主控 Antigravity 会精准提取、落盘并执行校验。

重要 API 契约（必须严格遵守，严禁虚构字段或方法）：
- `UITheme` (`const UiKit = preload("res://scripts/ui/ui_theme.gd")`):
  - 常量：`UiKit.WOOD`, `UiKit.GOLD`, `UiKit.PAPER`
  - 静态方法：`UiKit.box(fill, edge, padding) -> StyleBoxFlat`, `UiKit.icon(key: String) -> Texture2D`, `UiKit.sound(self, key: String)`, `UiKit.polarity_cn(pol: String) -> String`, `UiKit.category_cn(cat: String) -> String`, `UiKit.make_pill(text: String, bg: Color, fg: Color) -> PanelContainer`
- `GameData`:
  - `GameData.get_all_affixes(false) -> Array`（每项为 Dictionary，含字段：`id`, `name`, `polarity`, `category`, `sub_group`, `phase`, `implemented`, `description`, `flavor_text`, `value_score`）
- `ShopManager`:
  - `ShopManager.stats: Dictionary`（含 `total_revenue`, `total_visitors`, `total_sales`, `total_no_buy`）
  - `ShopManager.sales_log: Array[Dictionary]`（每项含 `timestamp`, `customer_name`, `card_name`, `price`, `bought`, 可选 `reason`）
  - `ShopManager.get_customer_spawn_rate_multiplier() -> float`
- `EconomyManager`:
  - `EconomyManager.gold: int`, `EconomyManager.materials: int`
  - `EconomyManager.ledger: Array[Dictionary]`（每项含 `timestamp`, `currency`, `delta`, `balance_gold`, `balance_materials`, `reason`, `ref_id`）
- **Godot 4.3 强类型铁律**：所有 `.get(...)`、`Dictionary`、`Array` 取值赋给新变量时必须写明具体类型（如 `var name_str: String = str(item.get("name", ""))`、`var val: int = int(...)`、`var ok: bool = bool(...)`），严禁 `var x := dict.get(...)` 触发 Variant 类型推断报错！

需要输出的 4 个完整文件：

1) `===FILE: tools/patch_stage3_data.py===`
幂等 Python 脚本：
- 读取 `game/data/affixes.json`，仅将以下 10 条词条的 `implemented` 设为 `True`（绝不改动其他字段、文本或顺序）：
  `i_choose_you`, `watermelon_ambush`, `bloom_everywhere`, `true_love`, `magnet`, `kung_fu`, `cao_bandit`, `easy_class`, `empty_city`, `wei_di`
- 幂等更新 `tools/validate_data.py` 中的 `stage2_impl = {...}` 行（位于 `validate_affixes` 函数第 393 行附近），把这 10 条并入集合（共 14 条非 P0 已实装词条：`programmer`, `product_manager`, `mushroom_lover`, `bold_werewolf` + 上述 10 条）。
- 校验 `affixes.json` 中 `implemented == True` 总数为 144，打印 `PASS: Stage 3 data patched (144 implemented affixes)`。

2) `===FILE: tools/generate_stage3_assets.py===`
使用 Python `PIL` (`Image`, `ImageDraw`) 生成 8 张暗暖奇幻 Hi-Bit 像素风 PNG（先在低分辨率画布手绘精确像素+深色外描边，再 `Image.Resampling.NEAREST` 放大到目标尺寸，透明背景，零糊边）：
- `game/assets/sprites/shadow_oval.png` (32x16)：半透明暖黑像素椭圆接触阴影（中心 alpha 约 115，外缘柔和像素阶梯）。
- `game/assets/sprites/ally_slime.png` (48x48)：可爱青翠史莱姆友好宠物，头顶悬浮鎏金天使光环、闪亮大眼睛与高光。
- `game/assets/sprites/proj_qigong.png` (24x24)：锐利暖金+青白核心的月牙形气功波。
- `game/assets/sprites/proj_magnet.png` (16x16)：经典红蓝双极银尖 U 型吸铁石像素弹幕。
- `game/assets/sprites/melon_slice.png` (24x24)：鲜红带黑籽的翠绿皮劈开西瓜切片与银色像素小刀。
- `game/assets/ui/icons/icon_book.png` (32x32)：暗红皮革鎏金包角魔法词条图鉴书图标。
- `game/assets/ui/icons/icon_ledger.png` (32x32)：羊皮纸账本配金色羽毛笔图标。
- `game/assets/ui/icons/icon_crown.png` (32x32)：嵌红宝石的鎏金 S 级品质王冠图标。
最后校验全部 8 张文件存在且尺寸准确并打印 `PASS: Stage 3 assets generated (8 files)`。

3) `===FILE: game/scripts/ui/codex_panel.gd===`
`class_name CodexPanel`、`extends PanelContainer`、`signal closed`：
- 居中大弹窗（`custom_minimum_size = Vector2(1040, 590)`，支持在屏幕中居中定位或由父容器布局，内部 `MarginContainer` + `VBoxContainer`）；
- 顶部标题栏：带 `UiKit.icon("book")` 图标 + 标题「词条图鉴 & 元素反应速查」+ 实时统计标签（`显示 X / 183 条 · 已实装 Y 条`）+ 右上角关闭按钮（触发 `UiKit.sound(self, "ui_click")` 并发射 `closed.emit()`）；
- 顶部紧凑速查卡片（深暖木框）：一目了然列出【三大元素反应】：
  - 燃烧 + 冰冻 = 水蒸气（额外扣 5% 最大血量）
  - 中毒 + 冰冻 = 我超冰（范围冰冻 + 扩散中毒）
  - 燃烧 + 感电 = 电火花（引爆 20% 伤害 + 5 秒免疫）
  以及【三大玩家负面异常】：萎缩（5秒每秒-5%上限）/ 压制（5秒攻击攻速正向加成减半）/ 创伤（5秒受伤+25%）；
- 筛选栏：按钮切换 `[全部] [正向] [负面] [混沌]` + 切换按钮 `[仅看已实装]`（支持高亮当前选中项）+ 搜索框 `LineEdit`（支持搜中文名、描述、梗文案或 ID）；
- 中部 `ScrollContainer` + 双列 `GridContainer`（`columns = 2`）展示词条卡片：每张卡用 `UiKit.box(...)`，顶部显示词条中文名 + `UiKit.make_pill(...)` 倾向/分类中文胶囊 + 状态徽章（`已实装` 亮绿 / `规划中` 暖灰）+ 估值分 `score`，中间为自动换行中文描述，底部斜体暖灰显示 `flavor_text` 梗文案；
- 公共方法 `refresh() -> void` 刷新全量词条并按当前筛选条件重建网格。

4) `===FILE: game/scripts/ui/ledger_panel.gd===`
`class_name LedgerPanel`、`extends PanelContainer`、`signal closed`：
- 居中弹窗（`custom_minimum_size = Vector2(900, 540)`）；
- 顶部标题栏：带 `UiKit.icon("ledger")` 图标 + 标题「店铺营业账本与经济流水」+ 右上角关闭按钮（播 `ui_click` 并发射 `closed.emit()`）；
- 4 张顶部 KPI 统计卡片（`HBoxContainer` 均分）：
  1. 累计营业额（`ShopManager.stats.get("total_revenue", 0)` 金币）
  2. 总来客数（`total_visitors` 人）
  3. 成交单数 / 转化率（`total_sales` 单 · 百分比）
  4. 当前客流倍率（`ShopManager.get_customer_spawn_rate_multiplier()` 如 `1.00x`）与当前余额（金币 / 材料）；
- 下部左右或上下分栏（清晰不挤）：
  - 主区「近期顾客交易记录（最近 30 条，倒序）」：成交单暖金高亮显示顾客名、买走卡牌名与 `+XX 金币`；未成交单暖灰显示顾客名与离店原因；空列表时显示友好提示；
  - 副区「近期经济流水（最近 12 条，倒序）」：显示货币（金币/材料）、变动额（正绿/负红）、中文翻译后的原因摘要与变动后余额；
- 公共方法 `refresh() -> void` 实时拉取 `ShopManager` 与 `EconomyManager` 数据刷新 UI。

请立刻开始，直接输出全部 4 个 `===FILE: ...===` 代码块。
