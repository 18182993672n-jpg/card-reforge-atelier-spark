# Stage 2A Execution Brief (for Company Codex `gpt-6.2-sol` high)

你只允许创建/修改以下文件与目录（绝对不要触碰 `game/scripts/combat/`、`game/scripts/forge/`、`game/scripts/shop/`、`game/scripts/main.gd`、`game/docs/`、`game/assets/ui/title_cover.png`、`game/assets/ui/shop_interior_bg.png`）：
- `tools/generate_audio.py`
- `tools/generate_pixel_assets.py`
- `game/assets/audio/`
- `game/assets/dungeon/`
- `game/assets/sprites/`
- `game/assets/ui/icons/`
- `game/autoload/audio_manager.gd`
- `game/data/cards.json`
- `game/data/affixes.json`
- `game/data/shop_config.json`
- `game/data/combat_config.json`

## 任务 1：零版权 16-bit 像素音效与双场景循环 BGM (`tools/generate_audio.py` + `game/assets/audio/` + `game/autoload/audio_manager.gd`)
1. 编写并运行纯 Python (`wave`, `math`, `struct`, `random` — 零第三方音频库依赖) 合成脚本 `tools/generate_audio.py`，生成 22050Hz 16-bit mono 柔和耐听（带 ADSR 包络、轻低通滤波、绝不刺耳爆音）的 WAV 音频文件到 `game/assets/audio/`：
   - **SFX（16 个）**：
     `ui_click.wav`, `ui_open.wav`, `forge_roll.wav`, `forge_jackpot.wav`, `forge_break.wav`, `coin_sell.wav`, `attack_shoot.wav`, `hit_normal.wav`, `hit_crit.wav`, `status_fire.wav`, `status_ice.wav`, `status_shock.wav`, `status_poison.wav`, `explosion.wav`, `dash.wav`, `chest_open.wav`, `victory.wav`, `defeat.wav`（共 18 个）
   - **BGM（2 首无缝循环，各 12–16 秒暖奇幻旋律）**：
     - `bgm_shop.wav`：温暖中世纪酒馆/铁匠铺鲁特琴+竖琴分解和弦循环（C大调/G大调柔和三角波+正弦泛音，音量克制）
     - `bgm_dungeon.wav`：紧张带节奏感的暗黑奇幻地牢探险 16-bit 旋律循环（D小调轻快低音线+方波/三角波旋律）
2. 编写 `game/autoload/audio_manager.gd`（Godot 4.3 Autoload `AudioManager`）：
   - 预加载并缓存所有 SFX 与 BGM（优先 `load("res://assets/audio/<key>.wav")`）；
   - 提供 `play_sfx(key: String, pitch_jitter: float = 0.06, volume_db: float = -4.0)`（内部维护 8 路 `AudioStreamPlayer` 池，防止重叠截断）；
   - 提供 `play_bgm(track_key: String)`（`"shop"` / `"dungeon"` / `"title"`，自动设置循环播放且同曲不重头播放）、`stop_bgm()`、`set_muted(muted: bool)`、`is_muted() -> bool`；
   - 在无头测试环境（`DisplayServer.get_name() == "headless"`）静默安全跳过播放不报错。

## 任务 2：全面升级高清暗暖 Hi-Bit 像素角色/顾客/矿洞/UI 图标素材 (`tools/generate_pixel_assets.py`)
保留已有全部地牢与精灵文件名不变，并扩展生成以下**同等刀刻般锐利的暗暖 Hi-Bit 像素 PNG**（禁止模糊抗锯齿，干净透明底）：
1. **角色与 5 类差异化顾客 2 帧动画**（`game/assets/sprites/`，每张 48×48，24×24 逻辑网格 ×2 NEAREST，全部默认朝左，风格与主角/森林鹿王高度统一）：
   - `hero_0.png`, `hero_1.png`（戴羽毛宽檐帽+蓝金围裙+皮靴的制卡工匠主角，2 帧轻快走路动画）
   - `cust_fire_0.png`, `cust_fire_1.png`（红袍火焰法师顾客）
   - `cust_ice_0.png`, `cust_ice_1.png`（蓝白尖帽冰雷学者顾客）
   - `cust_rich_0.png`, `cust_rich_1.png`（暗金礼帽礼服数值党土豪顾客）
   - `cust_gag_0.png`, `cust_gag_1.png`（紫黄小丑帽整活乐子人顾客）
   - `cust_rookie_0.png`, `cust_rookie_1.png`（绿斗篷背囊节俭新手顾客）
2. **P1 幽暗矿洞主题地牢与怪物素材**：
   - `game/assets/dungeon/`：`mine_floor_0.png` ~ `mine_floor_3.png` (32×32 深蓝灰黑曜石地面+微弱紫/蓝水晶矿脉)，`mine_wall_top.png`, `mine_wall_face.png` (32×32 暗紫玄武岩矿洞墙体)
   - `game/assets/sprites/`：`mine_golem_0.png`, `mine_golem_1.png` (48×48 紫晶石傀儡近战怪 2 帧)、`mine_bat_0.png`, `mine_bat_1.png` (48×48 发光矿洞蝠远程怪 2 帧)、`mine_boss.png` (96×96 暗金水晶巨像矿洞 Boss)、`werewolf.png` (48×48 悍跳狼词条变身的像素狼人形态)、`mushroom_hazard.png` (32×32 我爱吃蘑菇词条生成的发光红斑毒蘑菇)
3. **高清 UI 像素小图标**（`game/assets/ui/icons/`，32×32）：
   - `icon_gold.png`（鎏金像素金币）、`icon_material.png`（蓝紫符文锻造水晶）、`icon_card_3.png`（铜框3槽白卡）、`icon_card_5.png`（银框5槽白卡）、`icon_card_8.png`（金框8槽白卡）、`icon_plate.png`（金色母版印章图标）

## 任务 3：P1 配置表就绪 (`game/data/*.json`)
1. 更新 `game/data/cards.json`：
   - 开启 `"enable_dangerous_reforge": true`（P1 危险重铸上线！）；
   - 新增 `"master_plate"` 配置块：`{ "enabled": true, "craft_material_cost": 3, "replica_material_cost": 2, "max_copies": 6 }`。
2. 更新 `game/data/shop_config.json`：给 5 类顾客 `customer_archetypes` 增加 `"sprite_prefix"` 字段分别指向 `"cust_fire"`, `"cust_ice"`, `"cust_rich"`, `"cust_gag"`, `"cust_rookie"`（保留原 `sprite_folder` 字段兼容校验脚本）。
3. 更新 `game/data/affixes.json`：将 `programmer`、`product_manager`、`mushroom_lover`、`bold_werewolf` 4 条高节目效果 P1 词条的 `implemented` 设为 `true`（保持 `phase` 和其他 183 条原文字段不动，确保 `tools/validate_data.py` 100% 通过）。
4. 更新 `game/data/combat_config.json`：新增 `"themes"` 配置列出 `"forest"` 与 `"mine"`（含名称、奖励倍率 `mine: 1.45`、怪物难度倍率 `mine: 1.30`、地板/墙体贴图前缀）。

## 验收要求
- 依次运行：
  1. `python tools/generate_audio.py`
  2. `python tools/generate_pixel_assets.py`
  3. `python tools/validate_data.py`
- 确认全部脚本退出码为 `0`，校验全部音频 WAV（非空、有效采样率）与新增 PNG 均真实存在，然后简明回报产出清单。
