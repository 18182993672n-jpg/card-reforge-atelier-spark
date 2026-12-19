# Stage 3B 100x Quality & Gameplay Overhaul Brief (for Plus Codex `gpt-6.3-astra` medium)

前置说明：
- 公司版 Codex（Stage 3A）正在同步交付：
  - `game/scripts/ui/codex_panel.gd`（`class_name CodexPanel extends PanelContainer`，信号 `closed`，公共方法 `refresh()`）
  - `game/scripts/ui/ledger_panel.gd`（`class_name LedgerPanel extends PanelContainer`，信号 `closed`，公共方法 `refresh()`）
  - 新像素素材：`game/assets/sprites/shadow_oval.png`（接触阴影）、`ally_slime.png`（驯服宠物）、`proj_qigong.png`（气功波）、`proj_magnet.png`（吸铁石弹幕）、`melon_slice.png`（萨日朗西瓜）、`game/assets/ui/icons/icon_book.png`、`icon_ledger.png`、`icon_crown.png`
  - `affixes.json` 已将 10 条新增高节目效果 P1/P2 词条标为 `implemented: true`（`i_choose_you`, `watermelon_ambush`, `bloom_everywhere`, `true_love`, `magnet`, `kung_fu`, `cao_bandit`, `easy_class`, `empty_city`, `wei_di`）。
- 请通过 `UiKit.texture(...)` / `ResourceLoader.exists(...)` 对上述新素材与新面板做安全加载与回退，保证即使素材未导入前也不报错。
- **不要触碰** `game/project.godot`、`game/data/`、`tools/`、`game/scripts/ui/codex_panel.gd`、`game/scripts/ui/ledger_panel.gd`。

## 你的 5 大 100x 体验升级任务（全部使用 `node_repl` 读取 + `apply_patch` 修改，严守 Godot 4.3 强类型 GDScript 与 §6/§7 原子性不变量）

### 1. 视觉与 UI 皮肤大翻新 (`game/scripts/ui/ui_theme.gd` & `game/scripts/ui/title_screen.gd`)
- `title_screen.gd`：将 `cover.texture_filter` 改为 `Control.TEXTURE_FILTER_LINEAR`（彻底消除 1344×756 高清图缩放到 1280×720 的像素锯齿颤动！），底部增加版本角标 `TapTap 试玩版 · Stage 3`，按钮按下播放 `ui_click` 音效。
- `ui_theme.gd`：
  - 为 `box()` 增加柔和外阴影（`shadow_color = Color(0, 0, 0, 0.45)`, `shadow_size = 5`, `shadow_offset = Vector2(0, 3)`），让所有面板悬浮层次感拉满；
  - 新增 `card_rank(value_score_or_value: int) -> Dictionary` 返回 `{"grade": "S/A/B/C/D", "color": Color}`；
  - 新增 `polarity_cn(pol: String) -> String` 与 `category_cn(cat: String) -> String`（彻底消灭界面上的裸英文 `positive / mechanic` 标签！）；
  - 新增 `make_pill(text: String, bg: Color, fg: Color) -> PanelContainer` 生成精致彩色圆角标签胶囊。

### 2. 制卡台 100x 爽感重做 (`game/scripts/forge/forge_panel.gd`)
- 保留全部现有购买/重铸/危险重铸/预览确认/破产保底逻辑，全面升级表现：
  - 顶部草稿概览栏显示 **实时品质评级胶囊（`S / A / B / C / D`）** + **自定义卡牌命名输入框（`LineEdit`，点完成制卡时直接作为卡牌名字）**；
  - 左侧槽位按钮同时设置 `normal`、`hover`、`pressed` 三态 StyleBox（修复之前悬停变棕色的视觉跳变），并显示中文倾向/功能胶囊、清晰剩余次数或红色危险次数 `-1/3`；
  - 右侧羊皮纸详情区改用精美中文胶囊标签（`正向/负面/混沌` + `数值/效果/机制/场外/趣味`），不再显示裸英文；
  - 每次重铸成功时给右侧面板叠加一个流畅的 **Tween 弹性缩放 + 金/紫高光闪烁动效**；若抽到 `value_score >= 60` 的强力词条播放 `forge_jackpot` 音效，否则播放 `forge_roll`！

### 3. 店铺场景 100x 质感与便捷交互 (`game/scripts/shop/shop_scene.gd`)
- 背景 `shop_interior_bg.png` 使用 `CanvasItem.TEXTURE_FILTER_LINEAR` 消除缩屏噪点，所有小精灵与图标保持 `TEXTURE_FILTER_NEAREST`；
- 为主角与每位顾客脚底添加柔和阴影（`shadow_oval.png` 或程序化半透明椭圆 `Polygon2D`），彻底消除角色漂浮感；
- 左上角传送门与壁灯处添加轻微呼吸光晕动画（`ColorRect` / `Polygon2D` 缓动 alpha）；
- 顾客成交时在货架上方飘起亮金 `+XX 金币` 浮动飘字（类似战斗跳字反馈）；
- **新增鼠标/触屏直点交互**：玩家在未打开弹窗时，直接点击店铺内的制卡台、仓库、传送门区域或 6 张货架，即可直接打开对应界面（兼顾 WASD 走近按 `E` 与手机/鼠标一键直点）！

### 4. 地牢战斗 100x 手感升级 + 全量 144 词条实装 (`game/scripts/combat/dungeon_scene.gd`)
1. **战斗手感与可读性大升级**：
   - 角色、怪物、Boss、箭塔、友军宠物脚底全部加接触阴影；
   - **冲刺残影**：冲刺期间每 0.04s 留下 1 个淡蓝色半透明主角残影并 0.22s 淡出；
   - **远程怪与 Boss 发射预警**：发射弹幕前 0.35s 在怪脚下/身周显示红色收缩预警光环，大幅提升走位躲弹幕的动作爽感；
   - **房间切换淡入遮罩**（0.18s 平滑过渡不突兀）+ **`ESC` 暂停弹窗**（可继续战斗 / 开关音效 / 查看词条 / 撤退结算）；
   - **玩家实时 Buff/Debuff 状态栏**（显示在血条下方：实时列出 `萎缩 Xs`、`压制 Xs`、`创伤 Xs`、`狼人 Xs`、`并购 +X%`、`网瘾`、`康波周期` 等清晰彩色标签）。
2. **补齐此前 12 条漏接 P0 词条（消灭全部空壳 P0 词条）**：
   - **玩家三大负面状态**（写入 `player_statuses: Dictionary`，每帧推进倒计时）：
     - `atrophy`（萎缩：5 秒内每秒扣 5% 最大血量）：由 `autumn`（秋：攻击 25% 触发，每局最多 3 次）、`paraquat`（百草枯：燃烧 DoT 击杀时 5% 触发）、`western_branch`（西方树枝：吸血时 7% 触发）施加；
     - `suppression`（压制：5 秒内攻击与攻速正向加成减半，不影响基础属性）：由 `mentor`（攻击 25%）、`mother_in_law`（每杀 10 怪 20%）、`student_council_officer`（攻击 10%）施加；
     - `trauma`（创伤：5 秒内受到伤害 +25%）：由 `salt_in_the_wound`（受击 1%）、`buzz_cut`（每受击 10 次必触发）、`wei_di`（伟弟：每 120 秒 10% 概率触发 60 秒）施加；
   - `quant_financier`（量化金融男）：击杀小怪有 +10% 额外概率爆出 1 份锻造材料；
   - `moral_victory`（精神胜利法）：被敌人命中后头顶弹出醒目金色 `赢！` 大字并播放 `victory` 短音效，接下来 3 秒对该目标直接伤害降低 30%；
   - `internet_addiction`（网瘾）：每次进入未访问新房间时，50% 概率本房随机 1 项数值类属性 +100%，50% 概率 -50%（飘字提示并在状态栏显示）；
   - `kondratiev_cycle`（康波周期）：按探索房间数每 6 房切换一次 `攻击 +100%` / `攻击 -50%`（状态栏清晰标注「康波上行/下行」）。
3. **新增实装 10 条高传播力 P1/P2 词条**：
   - `i_choose_you`（就决定是你了！）：击杀非Boss怪 20% 概率驯服为友军宠物（使用 `ally_slime.png` 或金边史莱姆，上限 2 只，超 2 替换最早那只，自动追踪发射子弹攻击敌怪，跨房跟随！）；
   - `watermelon_ambush`（萨日朗！萨日朗！）：每次攻击随机附带 4 元素之一（已有元素则覆盖），受击怪头顶飘出西瓜/“这瓜保熟吗”趣味反馈；
   - `bloom_everywhere`（遍地开花）：当分裂弹（`depth == 1`）命中敌人时可继续二次分裂为 2 发（严格经 `CombatMath.get_allowed_split_count` 限死 `depth <= 2` 且总弹数 `<= 120`！）；
   - `true_love`（纯爱）：若本卡同时触发范围/额外伤害（如`渣男`），不再分给其他怪，而是把所有额外伤害浓缩叠加到当前命中的主目标身上！
   - `magnet`（吸铁石！）：每次主攻击若余额 >= 1 金币则扣 1 金币，子弹改用 `proj_magnet.png`，命中怪物使其眩晕（无法移动攻击）1 秒；
   - `kung_fu`（功夫）：每 3 次攻击额外发射 1 道可穿透敌人与箱子的气功波（`proj_qigong.png`，伤害 135%）；
   - `cao_bandit`（曹贼）：主角在战斗房内每移动累计 48px 有 1% 概率在身边安全位置突然刷出 1 只敌怪，并飘字“前面那个有胡子的就是曹贼！”（每房上限刷 3 只防无限刷）；
   - `easy_class`（水课）：记录上一战斗房清怪用时，越快则本房伤害增幅越高（如 5 秒内最高 +300%，30 秒线性衰减至 0%）；
   - `empty_city`（空城计）：每次命中敌怪，触发 10 秒内主角攻击 -10%、敌怪攻击 +5%（可刷新不无限叠死）。
   - **全部新状态纳入续局断点快照或干净重置，严守 Boss 5% 伤害封顶、数组安全遍历与原子结算！**

### 5. 仓库自由定价 + 图鉴/账本入口 + 首局 4 步轻引导 (`game/scripts/main.gd`)
- 顶部 HUD 增加 **「图鉴」**（加载 `codex_panel.gd`）与 **「账本」**（加载 `ledger_panel.gd`）两个紧凑按钮（带对应图标）；
- 仓库列表中，对 `in_warehouse` 状态的原创卡新增 **快捷定价档位切换**（`80% 促销 / 100% 估值 / 130% 溢价 / 160% 暴利 / 200% 坑土豪`，实时显示售价与预计买单倾向提示，点击上架按所选价格提交 `ShopManager.list_card_on_shelf(cid, -1, chosen_price)`）；
- 在店铺顶部栏下方增加一条精致半透明的 **首局 4 步轻引导横幅**（步骤 1：点制卡台或按 E 锻造首张卡牌 → 步骤 2：在仓库上架卖给顾客或装备出征 → 步骤 3：点击出征冒险进地牢获取材料 → 步骤 4：在仓库用 3 材料铸造母版体验复刻；每完成一步自动亮绿推进，4 步完成或点击「× 隐藏引导」后持久化隐藏）。

完成后简明汇报改动清单与新增接口，Antigravity 随后落地 Stage 3A 文件、配置导出模板并跑全量 Godot 4.3 无头回归测试！
