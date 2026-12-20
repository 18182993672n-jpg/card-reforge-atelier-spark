# 《卡牌词条重铸大师》 Shared Project Memory (AGENTS.md)

**当前开发入口**　[星火 0.15 交接说明](docs/HANDOFF.md) · [Godot 4.3 工程](Codex/outputs/Spark/project.godot)。下方 game/、旧工具路径和早期人员分工属于历史记录。当前版本的交易、战斗与存档测试从 Spark 目录运行 python3 tools/verify.py --godot godot --window。

## Project Goal
- Build **《卡牌词条重铸大师》** into a high-craft 2D Hi-Bit Pixel Art indie game targeting **TapTap (Android + PC/Steam)** using **Godot 4.3 (GDScript)** + pure-JSON data-driven architecture.
- Core Loop: Buy Blank Card (3/5/8 slots) -> Roll/Reforge Affixes -> Finalize Card -> Sell in Shop to NPC Customers OR Equip & Dungeon Expedition -> Earn Gold & Materials -> Craft again.

## Multi-Agent Division of Labor
- **Antigravity + Plus Codex (`codex-plus -m gpt-6.3-astra -c model_reasoning_effort="medium"`)**: Overall technical decisions, architecture, core Godot frameworks, autoload contracts, code review, integration & verification.
- **Company Codex (`codex-work`, `gpt-6.2-sol`, `high`)**: Heavy execution, full data transcription & JSON generation, batch affix configs, validation/simulation scripts, boilerplate scenes & tools.

## Local Toolchain
- **Godot 4.3 GUI**: `D:\Godot\Godot_v4.3-stable_win64.exe\Godot_v4.3-stable_win64.exe`
- **Godot 4.3 Console (Headless Test/Check)**: `D:\Godot\Godot_v4.3-stable_win64.exe\Godot_v4.3-stable_win64_console.exe`
- **Node / Python / Git**: Installed on PATH.
- **External Resources**: `tools/external/pixelfx` (MIT procedural pixel VFX library; export requires unpremultiply alpha or Godot `Add` blend mode for glow).

## Key Paths
- `game/` — Main Godot 4.3 project root (`project.godot`, `autoload/`, `data/`, `scripts/`, `scenes/`, `tests/`, `docs/`).
- `game/docs/gdd_v02_reference.md` — Ground-truth GDD V0.2 rules + complete verbatim Appendix A affix catalog.
- `game/docs/architecture.md` — Agreed Godot 4.3 architecture, signal contracts, JSON schemas & invariants (co-authored with Plus Codex 6.3 Astra).
- `UI设计资产/`, `角色设计资产/`, `怪物设计资产/`, `output/` — Existing art & animation prototypes (do NOT mutate raw source assets).

## Engineering Invariants
1. **Strict Separation**: Gameplay scripts read from `game/data/*.json`; never hardcode affix lists or economy numbers in GDScript.
2. **Atomic Transactions**: Economy deduction, card state transitions (`drafting`, `in_warehouse`, `listed`, `equipped`, `in_expedition`, `consumed`, `master_plate`), and save writes must be atomic with rollback on failure.
3. **Hard Guardrails**: Damage reduction & evasion capped at 90%; projectile splits max depth 2; max active projectiles capped; Boss %HP damage capped; roll pool fallback prevents infinite loops.
4. **Art Direction Target**: Unified dark-warm Hi-Bit Pixel Art (matching protagonist + Boss + shop UI).
5. **Testability**: Every subsystem must pass headless Godot 4.3 tests (`--headless --path game --script res://tests/run_tests.gd --quit`).

## Current Progress
- [x] Stage 0.1: GDD V0.2 audited, `AGENTS.md` + `gdd_v02_reference.md` created, Godot 4.3 verified.
- [x] Stage 0.2: Architecture alignment with Plus Codex (`gpt-6.3-astra` medium).
- [x] 六个核心脚本静态审校完成，切片 04–06 接口与待测风险见 [架构第 6 节](game/docs/architecture.md)。
- [x] Stage 0.3: Godot 4.3 core framework (`autoload/`, `scripts/`, tests) + full `data/*.json` via Work Codex (`gpt-6.2-sol` high) + Plus Codex §6 P0/P1 audit fixes verified via headless Godot 4.3 tests.
- [x] Stage 1 (P0 Vertical Slices 01–06): Complete Shop -> Forge -> Customers -> Auto-Aim Roguelike Combat -> Seeded Procedural Dungeon -> Boss/Reward/Shrine -> Atomic Settlement full loop + unpremultiplied `pixelfx` 10-VFX sheets + 25 dark-warm Hi-Bit pixel assets + Plus Codex §7 8-item P0/P1 audit fixes verified via Godot 4.3 headless suite.
- [x] Stage 2 (TapTap Polish & P1 Expansion): Brand-new crisp 1344x756 Hi-Bit Title Cover & clean Shop Interior BG + 18 SFX & 2 looping BGM (`AudioManager`) + 31 crisp Stage 2 sprites/mine tiles/UI icons (Work Codex) + `UITheme`, `TitleScreen`, P1 Master Plate & 6-copy Replica, Dangerous Reforge UI, Mine Dungeon, and 4 P1 affixes (`programmer`, `product_manager`, `mushroom_lover`, `bold_werewolf`) (Plus Codex) — verified `PASS=62, FAIL=0` in Godot 4.3 headless.
- [x] Stage 3 (100x Overall Polish, 144 Live Affixes, Codex/Ledger & TapTap Release Pipeline): Brand-new 512x512 Hi-Bit App Icon + 8 Stage 3 Hi-Bit sprites/icons + `CodexPanel` (183-affix compendium & elemental reaction cheat sheet) + `LedgerPanel` (shop KPIs, sales log & economy ledger) (Work Codex) + 100x UI/Shop/Forge/Dungeon overhaul, 0 hollow P0 affixes (all 12 missing P0 affixes wired) + 10 new P1/P2 affixes (= 144/183 truly live affixes), custom card naming, 5-tier free pricing (80%-200%), 4-step persistent onboarding, dash afterimages, attack telegraph rings, ESC pause & live Buff/Debuff HUD (Plus Codex) + Windows/Android `export_presets.cfg` & `tools/build_release.ps1` — verified `PASS=68, FAIL=0` in Godot 4.3 headless & 100k Monte Carlo PASS.

## Handoff Log
- `2026-12-12 | Antigravity | Initialized AGENTS.md, GDD V0.2 reference, Godot 4.3 path verification, and external pixelfx setup.`
- `2026-12-12 | Plus Codex (gpt-6.3-astra) | 审校制卡、仓库、店铺、存档、战斗与地牢。已记录出征锁与结算原子性、Boss 组合伤害超限及地图恢复契约。仅更新文档，待修复并执行 Godot 4.3 无头回归。`
- `2026-12-12 | Company Codex (gpt-6.2-sol) | Generated all 5 JSON configs (183 verbatim Appendix A affixes, P0/P1/P2=130/30/23) + tools/validate_data.py (100k Monte Carlo PASS).`
- `2026-12-12 | Antigravity | Built Godot 4.3 core framework, Slice 01-02(+03 preview) playable shop/forge scenes, fixed all 6 P0/P1 findings from Plus Codex §6, and verified 100% PASS on Godot 4.3 headless suite.`
- `2026-12-12 | Plus Codex (gpt-6.3-astra) | 审校切片 04–06 地牢战斗、VFX 与主入口，在 architecture.md §7 记录 5 项 P0 与 3 项 P1 风险。`
- `2026-12-12 | Antigravity | Built tools/export_pixelfx.mjs (10 unpremultiplied pixelfx VFX sheets) & tools/generate_pixel_assets.py (25 dark-warm Hi-Bit dungeon/sprite assets), implemented full playable Slices 04–06 (dungeon_scene.gd, vfx_player.gd, main.gd), resolved all 8 Plus Codex §7 P0/P1 issues, and verified full 3-cycle loop in Godot 4.3 headless.`
- `2026-12-12 | Company Codex (gpt-6.2-sol) | Authored tools/generate_audio.py (18 SFX + 2 looping BGM WAVs), game/autoload/audio_manager.gd, tools/generate_stage2_sprites.py (31 crisp Hi-Bit sprites/mine tiles/icons), and tools/patch_stage2_data.py.`
- `2026-12-12 | Plus Codex (gpt-6.3-astra) | Implemented Stage 2B core architecture across 11 scripts: ui_theme.gd, title_screen.gd, Master Plate & 6-copy Replica, Dangerous Reforge UI, Shop overhaul, Mine Dungeon theme, 4 P1 affixes, and AudioManager hooks.`
- `2026-12-12 | Antigravity | Art-directed new crisp 1344x756 title_cover.png & clean shop_interior_bg.png, aligned shop coordinates, landed & executed Work Codex pipelines, fixed 4 integration compiler details, and verified 62/62 PASS in Godot 4.3 headless.`
- `2026-12-12 | Company Codex (gpt-6.2-sol) | Authored tools/patch_stage3_data.py (144 live affixes), tools/generate_stage3_assets.py (8 Hi-Bit sprites/icons), game/scripts/ui/codex_panel.gd, and game/scripts/ui/ledger_panel.gd.`
- `2026-12-12 | Plus Codex (gpt-6.3-astra) | Executed Stage 3B 100x overhaul across 6 core scripts (ui_theme, title_screen, forge_panel, shop_scene, dungeon_scene, main): linear high-res BG filtering, drop shadows, S-D card rank, custom naming, 5-tier free pricing, 4-step guide, click-to-interact shop, combat telegraphs/afterimages/ESC pause/status bar, and all 22 newly wired P0/P1/P2 affixes (plus shared Boss 5% DoT cap fix).`
- `2026-12-12 | Antigravity | Generated crisp 512x512 app_icon.png, authored Windows/Android export_presets.cfg & tools/build_release.ps1, landed Stage 3A assets/panels, polished HUD layout/centering/ledger translations, expanded run_tests.gd to 68 assertions, and verified 68/68 PASS + 100k Monte Carlo PASS.`
- `2026-12-13 | Codex | 已将原无项目对话的工程及资料迁入 Codex/。篝火封面和新版制卡器对应 Codex/outputs/Dusk/project.godot（0.5），旧试玩版在 Codex/outputs/Ember/（0.4）。两者均独立于 game/。迁移清单、测试结果及原 Stage 3 的 AudioManager 注册问题见 Codex/README.md。`

- `2026-12-14 | Codex + Company Codex (gpt-6.2-sol high) | 最新试玩 Codex/outputs/Glimmer/project.godot（0.6）。制卡按 GDD 2.2 随机立即替换，科技哥新增三槽免费初抽。九房连廊、回访与独立存档，244 项逻辑、27 项模拟触控、100 种子 10604 次地图检查通过。原 game/ 补回 AudioManager 注册，68/68。说明见 Codex/outputs/Glimmer/README.md。`

- `2026-12-19 | Codex + Company Codex (gpt-6.2-sol high) | 最新试玩 Codex/outputs/Aurora/project.godot 0.7。草稿隔离试打、飞牌、回盾、精英支线与星印选择，aurora-v1 独立存档。254 项逻辑、33 项触控、100 种子 11072 次地图检查通过。构建与对比脚本见 Codex/work/v7，安卓尚未真机测试。`

- `Codex + Company Codex (gpt-6.2-sol high) | 最新试玩 Codex/outputs/Beacon/project.godot 0.8。三卡胚流派、预算与净收益、工坊、鹿王蓄力及夜巡。独立 beacon-v1 双档。279 逻辑、34 触控、11072 地图断言通过。设计与平衡分析见 Beacon/AUDIT.md，构建在 Codex/work/v8。`

- `Codex + Company Codex (gpt-6.2-sol high) | 最新试玩 Codex/outputs/Eclipse/project.godot 0.9。三幕24房、鹿王/熔卫/司祭、过幕与胜利结算，eclipse-v1 独立双档。279 逻辑、130 远征、36 模拟触控、28772 地图检查通过。构建在 Codex/work/v9，截图使用演示跳房，完整流程检查见 tests/campaign.gd。`

- 2026-12-19 | Codex + Company Codex | 最新试玩 Codex/outputs/Prism 0.10。制卡委托概率、含赏净收益、出征提示。决策和两周计划见 DIRECTOR.md。279 逻辑、130 跨幕、28772 地图、36 触控、四组各 4000 次重铸通过。安卓待真机。

- 2026-12-19 | Codex + Company Codex | 逐风 0.11 Codex/outputs/Stride。三向 66 份彩色网格，tools/rear.py 可重建背面，art/company.gd、motion.gd 和 cast.gd 负责分部动画与出手表现。74 项动作测试及既有玩法、跨幕、地图和触控检查通过。

- 2026-12-19 | Codex + Company Codex | 星纹 0.12 Codex/outputs/Opal。四枚刻印、追踪、引导重铸和实际概率预览。tests/marks.gd、temper.gd、touch_marks.gd 及原有回归通过，见 PLAYTEST.md。

- 2026-12-20 | Codex | 归灯 0.13 开发工程 Codex/outputs/Lantern，基于独立保留的 Opal 0.12。萤的三封委托、逐槽刻印概率、同卡试打归因、飞牌与护盾反馈、删槽初抽记录修复。桌面独立 lantern-v1 双档，Android 新包名 com.starlit.forge.lantern。Godot 4.3 下在工程中运行 python3 tools/verify.py --godot godot --window。设计见 docs/director-013.md，实测见 Codex/work/v13/README.md。真人首局、安卓真机与 Windows 实测仍待安排。

- 2026-12-20 | Codex | 星火 0.14 在 Codex/outputs/Spark，保留归灯 0.13。新手指引、施法动作、精准闪避、寻灯试炼、旅人来信与场景缓存。桌面双档 spark-v1，Android com.starlit.forge.spark。Godot 4.3 下用 python3 tools/verify.py --godot godot --window。测试记录与待验证项见 Codex/work/v14/README.md。手机模拟器的结果不能当作真机验收。

- 2026-12-20 | Codex | 星火 0.14.1 延续 Spark 存档与安卓包名，versionCode 15。首领各有独立徽记，地面预警按威胁和命中时间排序。修改卡胚后运行 godot --script res://tools/plates.gd 重建图集。完整图形复测含逐帧检查，详见 Codex/work/v141/README.md。

- 2026-12-20 | Codex | 最新开发版为星火 0.15（Codex/outputs/Spark，versionCode 16）。最后六次有战斗的远征存入 spark-v1 双档，重练从房间入口快照建立内存副本。保持制卡试打、远征重练与正式进度相互隔离。Godot 4.3 下 python3 tools/verify.py --godot godot --window 跑 33 项检查。流程、脚本对照和设备风险见 Codex/work/v15/README.md。六人首局和静音识别仍需真人。
