# Stage 2B Core Architecture & Gameplay Brief (for Plus Codex `gpt-6.3-astra` medium)

前置条件：Phase 2A 已由公司版 Codex 和图像生成器交付：
- 高清 16:9 封面 `game/assets/ui/title_cover.png` 与干净无内置人物/气泡的高清店铺底图 `game/assets/ui/shop_interior_bg.png`
- 音频管线 `game/autoload/audio_manager.gd` 与 20 个 WAV 音频 (`game/assets/audio/`)
- 2 帧主角 `hero_0/1.png`、5 类 2 帧顾客 `cust_fire/ice/rich/gag/rookie_0/1.png`、矿洞瓦片/怪物/Boss (`mine_floor_0..3`, `mine_wall_top/face`, `mine_golem_0/1`, `mine_bat_0/1`, `mine_boss.png`)、`werewolf.png`、`mushroom_hazard.png` 及 6 个 UI 图标 (`game/assets/ui/icons/`)
- 更新后的 `cards.json`（含 `enable_dangerous_reforge: true` 与 `master_plate` 配置）、`shop_config.json`（含 `sprite_prefix`）、`combat_config.json`（含 `themes: forest / mine`）、`affixes.json`（4 条新 P1 词条已标 `implemented: true`）。

## 你的职责范围（请直接编写/升级以下 Godot 4.3 核心代码，严守强类型 GDScript 与零解析警告）

### 1. 统一暗暖奇幻像素 UI 主题 (`game/scripts/ui/ui_theme.gd`)
- `class_name UITheme extends RefCounted`
- 提供可复用的主题与 StyleBox 工厂（深暗木底 `#1d1412`、鎏金边框 `#c99642`、羊皮纸面板 `#d5bfa0`、悬停/按下/禁用态按钮、危险重铸暗红警示按钮、手机 6 寸横屏友好字号与内边距）。

### 2. 全新高清封面启动页 (`game/scripts/ui/title_screen.gd`)
- `class_name TitleScreen extends Control`
- 使用 `res://assets/ui/title_cover.png` 铺满全屏（清晰显示，不模糊），叠加轻微上下暗角渐变与程序化飘动暖金火星粒子；
- 顶部居中暗木鎏金主标题牌《卡牌词条重铸大师》+ 副标题；
- 底部居中主菜单按钮：`继续经营`（有存档时高亮可用并显示存档金币与卡牌数）、`全新开局`、`音效：开/关`；
- 信号：`continue_requested`、`new_game_requested`。

### 3. P1 母版制版与 6 次复刻（盘活地牢材料）
- 在 `game/scripts/core/card_instance.gd` 新增 `replica_remaining: int = 0` 字段并加入 `to_dict()` / `from_dict()`；
- 在 `game/autoload/inventory_manager.gd` 实现：
  - `craft_master_plate(card_id: String) -> Dictionary`：校验 `state == STATE_IN_WAREHOUSE`、`source != "replica"` 且材料足够（读取 `cards.json -> master_plate.craft_material_cost`，默认 3）；原子扣材料、改状态为 `STATE_MASTER_PLATE`、设置 `replica_remaining = max_copies`（6）、调用 `SaveManager.save_game()`（落盘失败全量回滚）；
  - `produce_replica_from_plate(plate_card_id: String) -> Dictionary`：校验 `state == STATE_MASTER_PLATE`、`replica_remaining > 0`、材料足够（`replica_material_cost`，默认 2）；原子扣材料、减 `replica_remaining`、生成同槽同词条新卡（`source = "replica"`，`display_name = plate.display_name + " [复刻]"`，`state = STATE_IN_WAREHOUSE`）并落盘（失败全量回滚）；
  - `start_expedition(map_seed: int, theme_id: String = "forest") -> Dictionary`：在 `active_expedition` 中记录 `"theme_id": theme_id`（默认 `"forest"`，兼容旧调用）；
- 在 `game/autoload/shop_manager.gd` 的 `list_card_on_shelf` 强拦截 `card.source == "replica"`（复刻卡仅限出征，禁止上架卖给 NPC）。

### 4. 制卡器危险重铸 UI + 店铺画质翻新
- `game/scripts/forge/forge_panel.gd`：
  - 应用 `UITheme` + 显示 3/5/8 槽白卡图标（`icon_card_3/5/8.png`）；
  - 接入 `AudioManager.play_sfx`（买卡/重铸/碎卡/成卡）；
  - 当某槽 `remaining_reforges == 0` 且配置允许危险重铸且 `dangerous_used < 3` 时，把按钮切换为暗红警示样式 **「危险重铸 (-1/3 | 20%碎卡)」**（随次数递进显示 `-2/3 | 45%`、`-3/3 | 75%`）；若触发碎卡则播放 `forge_break` 并给出醒目提示。
- `game/scripts/shop/shop_scene.gd`：
  - 底图替换为全新干净高清的 `res://assets/ui/shop_interior_bg.png`（若不存在则回退 `shop_bg.jpg`）；
  - 主角改用 `hero_0.png` / `hero_1.png` 2 帧流畅走路动画；
  - 5 类顾客根据 `customer_data["sprite_prefix"]` 加载对应的 `cust_*_0.png` / `cust_*_1.png` 2 帧走路动画；
  - 在售货架上直接渲染对应规格的小卡牌图标（`icon_card_3/5/8.png`），成交时播放 `coin_sell` 音效。

### 5. 矿洞主题关卡 + 4 条爆笑 P1 词条 + 音效串联 (`dungeon_scene.gd` & `main.gd`)
- `game/scripts/main.gd`：
  - 接入 `UITheme`、`TitleScreen`（开局先展示全新高清封面启动页，点击继续/新开局后平滑进入店铺并播放 `AudioManager.play_bgm("shop")`，进地牢切换 `AudioManager.play_bgm("dungeon")`）；
  - 顶部 HUD 增加金币/材料图标、音效静音按钮；
  - 仓库面板增加 **「铸造母版(3材料)」** 与 **「母版复刻(2材料 | 剩X/6)」** 分组展示与一键操作；
  - 点击出征时弹出简洁**地牢主题选择弹窗**（`迷雾森林 [1.0×]` vs `水晶矿洞 [难度1.3× / 收益1.45×]`），再调用 `InventoryManager.start_expedition(seed, theme_id)`；
  - 注意：`main.gd` 在无头测试下也能安全实例化不报错。
- `game/scripts/combat/dungeon_scene.gd`：
  - 按 `active_expedition["theme_id"]`（`"forest"` / `"mine"`）动态切换地面/墙体贴图（`mine_floor_0..3`、`mine_wall_top/face`）、普通怪（`mine_golem_0/1`、`mine_bat_0/1`）、Boss（`mine_boss.png`「水晶巨像 Boss」）以及血攻/掉落倍率；
  - 在攻击、命中、暴击、4 异常、爆炸、冲刺、开箱、胜利、失败全节点接入 `AudioManager.play_sfx(...)`；
  - 实装 4 条 P1 词条（严格按 `affixes.json` 稳定 ID）：
    1. `programmer`（程序猿）：每次攻击 0.5% 概率（S10 调试或首房可测）弹出游戏内安全 **「程序猿热修控制台」** 暂停战斗三选一（接下来 5 次攻击伤害×2.5 / 攻速×2 / 立即恢复 50% 血量）；
    2. `product_manager`（产品经理）：每次攻击 0.5% 概率弹出游戏内安全 **「产品经理需求评审窗」** 暂停战斗三选一（直接砍掉本房 1 只非Boss怪 / 本房全部非Boss怪血量减半 / 额外奖励 +35 金币）；
    3. `mushroom_lover`（我爱吃蘑菇）：战斗房内每 5 秒在可行走地面生成 1 颗 `mushroom_hazard.png`，主角踩上去立即清除；场上超过 2 颗未踩蘑菇时触发失败结算并按规则剥夺本局奖励；
    4. `bold_werewolf`（悍跳狼）：累计每击杀 10 只怪，下次攻击变身 `werewolf.png` 持续 5 秒（全数值类属性 +200%、必暴击、+30% 吸血），并在 HUD/飘字给出醒目提示。
  - 严守此前 §6/§7 全部不变量（续局不重扣、原子断点、Boss 5% 封顶、安全数组遍历、Space 冲刺 / E 交互无冲突）。

完成后简明回报改动清单，我（Antigravity）随后负责视觉核验、注册 `AudioManager` 到 `project.godot` 并运行全量 Godot 4.3 无头回归测试！
