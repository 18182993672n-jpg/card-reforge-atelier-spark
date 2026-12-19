# 《卡牌词条重铸大师》Godot 4.3 正式工程架构与数据契约 (Architecture Spec v1.0)

> 适用引擎：`Godot 4.3.stable`（GDScript）  
> 目标平台：TapTap 手机横屏优先（Android APK）+ PC（TapTap PC / Steam）+ Web 试玩  
> 事实源：[gdd_v02_reference.md](./game/docs/gdd_v02_reference.md)

---

## 1. Godot 4.3 工程目录结构 (`./game\`)

```text
game/
├── project.godot                 # 1280x720 横屏, canvas_items/expand, nearest 像素过滤, Autoload 注册
├── docs/
│   ├── gdd_v02_reference.md      # 策划与附录 A 完整原文
│   └── architecture.md           # 本文档（架构与 JSON 契约）
├── data/                         # 【纯数据层】由 Company Codex 维护与校验，引擎代码只读不写死
│   ├── affixes.json              # 全量 183 条词条（含 P0 完整可执行参数 + P1/P2 结构化占位）
│   ├── cards.json                # 3/5/8 槽白卡配置、重铸规则开关、估值与回收公式、破产保护
│   ├── shop_config.json          # 顾客类型、来访参数、预算偏好、货架配置
│   ├── combat_config.json        # 基础数值、异常状态定义、防爆护栏上限、房间生成配置
│   └── monsters.json             # 森林/矿洞/Boss 怪物池（P0 先启近战+远程）
├── autoload/                     # 【全局核心单例】按依赖顺序加载
│   ├── event_bus.gd              # 跨模块最小事件总线 (CardCreated/Listed/Sold/Expedition...)
│   ├── game_data.gd              # JSON 加载器、索引缓存、Schema 断言、概率池构建
│   ├── economy_manager.gd        # S01 唯一金币/材料账本、原子扣加、流水记录
│   ├── inventory_manager.gd      # S07 卡牌实例仓库、状态占用校验、上架/装备互斥、破产保底
│   ├── card_forge_system.gd      # A 系统规则引擎：买白卡、二层概率抽词、原子重铸、即时词条触发
│   ├── shop_manager.gd           # S02 经营规则：货架管理、顾客生成、购买判定、小长假 modifier
│   ├── save_manager.gd           # S08 原子 JSON 存档（tmp 替换）、断线恢复、防复制
│   └── debug_tools.gd            # S10 调试接口：加钱、指定词条注入、固定种子、强招顾客
├── scripts/
│   ├── core/
│   │   ├── card_instance.gd      # 卡牌运行时数据结构与序列化/反序列化
│   │   ├── combat_math.gd        # S03 统一伤害/吸血/闪避/减伤/异常状态计算管线
│   │   └── dungeon_generator.gd  # S04 Seed 房间连接图 + 房型分配 + BFS 连通性校验
│   ├── shop/                     # 切片 01 & 03 场景控制脚本（玩家走动、交互点、NPC 状态机）
│   ├── forge/                    # 切片 02 制卡器 UI 控制器
│   └── combat/                   # 切片 04 & 05 战斗冒险场景脚本
├── scenes/
│   ├── main.tscn                 # 主入口（启动/切场景 + S10 调试浮层）
│   ├── shop/
│   │   └── shop_scene.tscn       # 切片 01/03 像素店铺场景
│   ├── forge/
│   │   └── forge_panel.tscn      # 切片 02 制卡器界面（手机横屏友好布局）
│   └── combat/
│       └── dungeon_scene.tscn    # 切片 04/05 战斗冒险场景
├── assets/                       # 规范化后导入 Godot 的游戏运行资源
└── tests/
    └── run_tests.gd              # Godot 4.3 --headless 自动化回归测试入口
```

---

## 2. 渲染与手机横屏配置（`project.godot`）
- **逻辑分辨率**：`1280 x 720`（16:9 手机横屏黄金比例）
- **缩放模式**：`window/stretch/mode = "canvas_items"`，`window/stretch/aspect = "expand"`
- **像素渲染**：`rendering/textures/canvas_textures/default_texture_filter = 0`（Nearest，确保 Hi-Bit 像素锐利不糊）
- **渲染器**：`gl_compatibility`（对安卓中低端机、模拟器、PC、Web 兼容性最好）

---

## 3. Autoload 核心契约与不变式

### 3.1 `EventBus`（全局信号）
- `card_created(card_id: String, source: String)`
- `card_listed(card_id: String, shelf_index: int, price: int)`
- `card_delisted(card_id: String, shelf_index: int)`
- `customer_arrived(customer_data: Dictionary)`
- `card_sold(card_id: String, customer_id: String, price: int)`
- `expedition_started(card_id: String, seed: int)`
- `expedition_ended(card_id: String, result: Dictionary)`
- `economy_changed(gold: int, materials: int, reason: String)`
- `shop_modifier_added(modifier: Dictionary)`
- `toast_requested(message: String, severity: String)`

### 3.2 卡牌生命周期状态机（`InventoryManager` 强制唯一占用）
枚举 `CardState`：
- `drafting`（制作中，未入库）
- `in_warehouse`（仓库可用）
- `listed`（货架在售）
- `equipped`（已装入出征槽）
- `in_expedition`（出征锁定中）
- `consumed`（出征结束消耗）
- `sold`（已售出移除）
- `master_plate`（P1 母版）

**硬约束**：
- 同一张卡任一时刻只能处于一个状态；
- `listed`、`equipped`、`in_expedition` 三者严格互斥；
- 任何状态迁移与资金变化必须在同一个同步调用中完成并触发 `SaveManager.mark_dirty()`。

### 3.3 制卡器原子重铸与即时词条规则（`CardForgeSystem`）
1. **配置化交互开关**（位于 `cards.json` 的 `forge_rules`，方便随时按测试手感切换）：
   - `auto_fill_initial_slots`: `true`（买白卡后自动为初始槽抽取词条；设为 `false` 则为空槽逐格点开）
   - `reforge_mode`: `"overwrite"`（默认按 GDD V0.2 直接覆盖不可撤销；可选 `"preview_confirm"` 支持先预览再选替换/放弃）
   - `enable_dangerous_reforge`: `false`（P0 关闭，P1 开启后支持 `-1/3` ~ `-3/3` 递增毁卡概率）
2. **单次重铸原子步骤**：
   1. 校验卡牌处于 `drafting`、槽位合法、剩余重铸次数 > 0、资金充足（含 `重修` 加价倍率）；
   2. 在不改动状态前先完成候选池过滤与抽取（若目标二级池为空，按“同倾向其他非空二级池 → 全倾向非空池”降级，绝不死循环）；
   3. 原子扣费 + 扣减槽位次数 + 写入新词条；
   4. 若新词条属于即时生效类（`trigger == "on_forge_apply"`），按安全规则执行且**禁止递归自触发**：
      - `tech_bro`（科技哥）：增加 3 个槽位（受 `max_total_slots = 14` 与单卡最多触发 2 次上限限制），新槽根据配置自动抽词或置空；
      - `fail_exam`（挂科）：从“非本槽且已有词条”的其他槽位随机清空 1 个词条；若无其他词条，则删除 1 个其他空槽（保持至少 1 槽，**绝不删自己**）；
      - `retake_course`（重修）：清空除自身所在槽外的所有已有词条，将当前所有现存槽位（保留科技哥/挂科后的槽位数）的重铸次数重置为白卡初始值，并令本卡后续重铸费用倍率 `+= 1.0`（价格 +100%）；
      - `blind_date`（相亲）：尝试扣 50 金币；若余额不足则不扣为负，而是向 `pending_battle_penalties` 写入 `{"id": "blind_date_penalty", "stat_mult": -0.5, "remaining_battles": 1}`；
      - `short_holiday`（小长假）：向 `ShopManager` 注入持续 1800 秒的 `customer_spawn_rate_mult: -0.20` modifier。
3. **退出保护**：制作中退出前自动保存 `active_draft_card`，重新打开制卡器继续制作，防止刷词条或吞钱。

### 3.4 经济防软锁与战斗护栏
- **破产保护**：当 `gold < cheapest_blank_card_price` 且仓库+货架均无可用卡且无进行中草稿卡时，允许免费领取 1 张 3 槽基础白卡（带 `is_starter_grant = true` 标记）；同时支持仓库闲置卡按基础估值 `35%` 一键回收。
- **战斗护栏**（`combat_config.json`）：
  - 减伤上限 `0.90`，闪避上限 `0.90`；
  - 攻速倍率上限 `5.0`（+400%）；
  - 投射物分裂最大递归深度 `2`，同屏投射物上限 `120`；
  - 对 Boss 单次百分比生命伤害上限 `0.05`（5% Boss 最大血量），避免 `氢弹`/`电火花` 秒杀 Boss。

---

## 4. JSON 数据契约（供 Company Codex `gpt-6.2-sol` 精确生成）

### 4.1 `game/data/affixes.json`
顶层结构：
```json
{
  "schema_version": 1,
  "roll_weights": {
    "polarity": { "positive": 0.50, "negative": 0.20, "chaos": 0.30 },
    "category_by_polarity": {
      "positive": { "stat": 0.30, "effect": 0.30, "mechanic": 0.20, "meta": 0.10, "fun": 0.10 },
      "negative": { "stat": 0.30, "effect": 0.30, "mechanic": 0.20, "meta": 0.10, "fun": 0.10 },
      "chaos":    { "mechanic": 0.50, "meta": 0.30, "fun": 0.20 }
    }
  },
  "affixes": [
    {
      "id": "pos_stat_atk_100",
      "name": "攻击+100%",
      "polarity": "positive",
      "category": "stat",
      "sub_group": "tier_1",
      "phase": "P0",
      "implemented": true,
      "trigger": "passive_stat",
      "target": "player",
      "description": "攻击力提升 100%",
      "flavor_text": "",
      "params": { "stat": "attack", "mode": "add_pct", "value": 1.0 },
      "exclusive_groups": [],
      "tags": ["damage", "stat"],
      "value_score": 100
    }
  ]
}
```
字段约束：
- `id`: 全库唯一 `snake_case` 英文 ID（中文改名不影响引用）。
- `polarity`: `"positive" | "negative" | "chaos"`。
- `category`: `"stat" | "effect" | "mechanic" | "meta" | "fun"`。
- `phase`: `"P0" | "P1" | "P2"`。**P0 词条必须满足**：每个在 `category_by_polarity` 中出现过的 `(polarity, category)` 组合至少有 1 条 `phase == "P0"` 且 `implemented == true` 的词条，保证 P0 抽奖池完全匹配二层概率且不落空！
- `trigger`: `"passive_stat" | "on_attack" | "on_hit" | "on_hurt" | "on_kill" | "on_status_applied" | "on_room_enter" | "on_battle_start" | "on_battle_end" | "on_forge_apply" | "passive_meta" | "passive_combat" | "special_fun"`。
- `exclusive_groups`: 字符串数组，如 `程序猿` 与 `产品经理` 均包含 `"dev_vs_pm"`。
- `value_score`: 供店铺估值公式使用的基础分值（正向为正，负面可为负或低值，趣味/混沌有独特溢价标签）。

### 4.2 `game/data/cards.json`
包含：
- `blank_cards`: 数组，含 `light_3`（3 槽，建议售价 `40` 金币，基础重铸费 `12`）、`standard_5`（5 槽，建议售价 `90`，基础重铸费 `18`）、`heavy_8`（8 槽，建议售价 `180`，基础重铸费 `26`），以及 `base_reforges_per_slot: 3`、`dangerous_reforges_per_slot: 3`、`dangerous_break_chances: [0.20, 0.45, 0.75]`。
- `forge_rules`: `auto_fill_initial_slots`、`reforge_mode`、`enable_dangerous_reforge`、`max_total_slots: 14`、`max_expand_triggers_per_card: 2`、`allow_duplicate_affix_on_card: false`。
- `economy_defaults`: `starting_gold: 160`、`starting_materials: 0`、`recycle_refund_ratio: 0.35`、`bankruptcy_free_card_type: "light_3"`、`max_equipped_cards_p0: 1`。
- `valuation`: `base_cost_multiplier: 1.0`、`score_to_gold: 1.5`、`min_card_value: 15`、`max_price_ratio: 2.5`。

### 4.3 `game/data/shop_config.json`
包含：`shelf_count: 6`、`arrival_interval_sec: [6.0, 11.0]`、`max_concurrent_customers: 4`、`browse_duration_sec: [2.5, 4.5]`、`customer_archetypes`（至少 5 类特色顾客：火焰狂热者、冰雷控场师、数值党土豪、整活乐子人、节俭新手，各自含 `preferred_tags`、`budget_range`、`price_sensitivity`、`base_buy_likelihood`、`sprite_folder`）。

### 4.4 `game/data/combat_config.json` & `game/data/monsters.json`
- `combat_config.json`: 玩家基础属性（`max_hp: 100`, `attack: 16`, `attack_speed: 1.5`, `move_speed: 190`, `crit_rate: 0.10`, `crit_damage: 1.5`, `damage_reduction: 0.0`, `evasion: 0.0`, `lifesteal: 0.0`）、4 种基础异常参数（燃烧/中毒/冰冻/感电）、3 种负面异常参数（萎缩/压制/创伤）、硬护栏上限、地牢生成参数（`room_count: 6`, `branch_rate: 0.35`）。
- `monsters.json`: 至少包含森林怪 6 种（前 2 种设为 `phase: "P0"`：近战追击史莱姆、远程射手孢子）、矿洞怪 6 种、森林鹿 Boss 1 种，对应工作区 `怪物设计资产/` 路径。

---

## 5. 开发期 3 大高危实现风险与防护
1. **即时词条重入与槽位越界**：`重修` + `科技哥` + `挂科` 连续出现时容易引发数组下标错乱或死循环；必须通过 `SlotState` 显式结构 + 统一索引校验 + 单元测试覆盖三者所有排列组合。
2. **GDScript 字典浅拷贝污染配置**：所有从 `GameData` 读取的词条/怪物配置返回给运行时前必须 `.duplicate(true)` 或仅只读引用，严禁直接修改缓存字典。
3. **存档与交易非原子性导致刷金币/刷卡**：采用 `user://save.json.tmp` 写入成功后再原子替换 `user://save.json`，且在出征开始即刻落盘锁定卡牌状态。

---

## 6. Plus Codex (gpt-6.3-astra) 核心框架审校结论

2026-12-12 · Godot 4.3 静态审校。行号以本次工作区为准，前四个管理脚本位于 `game/autoload/`，战斗和地牢脚本位于 `game/scripts/core/`。以下契约是切片接入条件，尚未在代码中落实。优先处理出征存档与结算，再开放实际奖励。

### 6.1 交易、状态机与恢复

| 代码位置 | 可触发的失效路径 | 必须满足的约束 |
|---|---|---|
| `inventory_manager.gd:159–183,207–232` | 锁卡只把 seed 发给监听者，未标脏或保存。崩溃可能回到已装备，稍后另一次保存又可能只留下锁、没有地图。结束时先清锁，即使卡缺失或状态错误仍发结束信号并返回成功。旧回调还可能消耗下一局的卡。 | 开始与结束按 §6.2 的局标识校验并提交。任何校验失败都保留原锁，不发奖、不广播成功。 |
| `save_manager.gd:4–11,29–56,59–78` | 标脏仅置位。临时文件写入、刷新后未核验错误，首次改名失败就尝试删除旧档，若删除成功而重试失败，主档丢失。读档只检查顶层字典，连 `{}` 都能进入逐模块覆盖流程。 | 以实际路径 `user://save_v1.json` 为准。校验临时文件完整性、版本及跨模块引用，保留可恢复的上一份有效档。先在临时状态完成校验与迁移，再整体切换，失败保持原内存与有效档。 |
| `card_forge_system.gd:41–71,141–170,217–231`、`shop_manager.gd:72–88,219–238`、`inventory_manager.gd:95–125` | 扣款信号早于建卡或扣次（`economy_manager.gd:33–41`），上架信号早于填架，售出信号早于清架和入账。同步监听者可读取或保存半成品。定稿与成交均忽略保存失败并返回成功。 | 跨模块命令禁止重入。暂存卡、货架、账本、流水与即时效果，持久化成功后统一发布事件。失败恢复操作前快照并返回错误。 |
| `inventory_manager.gd:128–150,186–196,219–232`、`shop_manager.gd:274–282` | 装备、卸装、回收未自行标脏。坏档装备列表若为 `[A,A]`，上限为 1 时换装首次移除一个 A，第二次卸装失败，循环不再前进。货架允许重复引用且不核对卡上架位。 | 校验装备容量为正、ID 唯一、状态与索引双向一致，卸装失败立即退出。校验草稿 ID 与仓库互斥，序号不得生成已有 ID。 |
| `shop_manager.gd:162–174,206–223` | 评估检查预算，成交只重读架位。现有场景连续调用两步（`scripts/shop/shop_scene.gd:321–323`），若以后跨帧换货，顾客可能买到超预算的另一张卡。 | 成交绑定顾客、架位、卡 ID 和报价，复核预算与在售状态。报价失效则拒绝，禁止重掷购买概率。 |
| `card_forge_system.gd:29–41,75–80,83–101,159–182,352–355` | 直接传 `is_free_starter=true` 可绕过破产检查并指定高档卡。可选预览模式下仍可开空槽，挂科可能删除空槽使预览索引失效，确认先清预览再检查，也未复核互斥。 | 免费入口内部校验资格与配置卡型。预览期间冻结其他改槽操作，确认时核对原槽、原词条与兼容性，失败保留预览。默认覆盖模式不触发此预览问题。 |

### 6.2 切片 04–06 接口与验收条件

**04 · 战斗**

- `combat_math.gd:13–23,63–93,142–160,177–185,214–218`。以 `combat_config.player_base`、已解析的词条字典数组、完整配置、当局惩罚快照及动态上下文调用 `aggregate_player_stats`。每次从基础值重算，禁止把上次结果再次叠加。当前通用分支不辨 trigger 和 mode，相亲只调整攻、血、攻速、移速，遗漏 `stat_groups.numeric` 中的暴伤。按配置分组和运算模式执行，减伤与闪避最高 90%，攻速最高 5 倍。给 `calculate_hit` 显式传入当局战斗 RNG。
- `combat_math.gd:239–262,286–300`。1000 HP 上限的 Boss 已燃烧且未冰冻，首次施加冰冻并启用 `steam` 时，两处各加 50，返回 100。以一次命中为单位汇总百分比伤害后封顶 50，普通伤害单独计算。该函数原地修改目标状态，战斗层负责按配置推进持续时间和 `_immune` 倒计时，否则电火花写入的 5 秒免疫不会解除（253–256、269–278）。
- `combat_math.gd:307–315` 仅检查当前数量。已有 119 发时一次检查后生成两发会达到 121。生成器必须按剩余容量预留名额，所有来源共享 120 发上限，根深度 0，子弹深度加一，深度 2 停止分裂，销毁只释放一次。
- `card_forge_system.gd:320–325,367–381`、`combat_math.gd:95–139` 仍硬编码扩槽量、扣款、客流效果及多项倍率。以稳定 ID 分派行为，从 JSON 的 `params` 读取数值，禁止依赖展示名。配置变更应能直接改变测试结果。

**05 · 地牢**

- `dungeon_generator.gd:20–26,36–84,100–139,168–186`。调用 `generate_dungeon(seed, combat_cfg["dungeon"])`。当前 `branch_rate` 只影响支房类型，设为 0 仍会补支房。主干与支路分别限制 80、100 次尝试，BFS 通过也可能少房，固定兜底仅 4 房。接入前统一分支率语义，普通图必须满足目标房数、唯一且不同的起终点、至少一个奖励房、双向门和全图可达。异常图明确标记 `is_fallback`，按实际房数结算。
- `dungeon_generator.gd:86–98,142–149`。按排序门位匹配 `template_id`，只沿声明的门移动。运行时以 `Vector2i` 为键，存档用整数坐标对与房间记录数组，恢复后重建索引并复验。保存种子、生成版本、当前位置、已清房和已领奖集合，重访及读档不得重复发奖。

**06 · 出征与全闭环**

1. 开始时校验唯一装备卡且无活动局。生成唯一 `run_id`，将 `equipped → in_expedition`、卡 ID、seed、地图进度、战斗 RNG 状态及 `consume_pending_battle_penalties()` 的结果一并保存。成功后才发 `expedition_started(card_id, seed)` 并切场景。恢复同一局复用快照，禁止再次扣减惩罚次数。
2. 结束请求携带 `run_id`、`card_id`、结果和奖励明细。匹配活动局及锁卡状态后，统一提交耗卡、金币和材料流水、清锁与已结算标记。成功后发 `expedition_ended(card_id, result)`，在 result 中保留局标识。重复或过期请求不得改变余额或当前局，失败允许原局重试。事件监听者只展示结果，不再入账。
3. 无头回归须补测上述边界，尤其是临时写入与替换失败、锁卡后重启、旧局迟到回调、结算重放、组合百分比伤害、投射物临界容量和同种子地图往返。现有 `tests/run_tests.gd:130–134,149–164` 的读档断言只比对金币，电火花、深度与多种子连通性测试也未覆盖这些组合。本次未执行引擎回归。

## 7. Plus Codex (gpt-6.3-astra) 切片 04-06 审校结论

静态审校，行号对应本次工作区。优先修复出征快照和结算失败路径。

### P0

- **VC 重扣与免费加成**（`main.gd:33–34,367–371`，`dungeon_scene.gd:169–176,1552–1553`，`inventory_manager.gd:217–231`，`combat_math.gd:125–130`）。每次续局余额足够就再扣 50，余额不足仍加属性，原已付款者还会失去胜利返款资格。按 run_id 将扣款、付款标记与锁卡一次提交并共同回滚。续局只读标记，加成和返款共用该条件。
- **已领标记与收益分离**（`dungeon_scene.gd:130–176,451–469,590–616,1261–1271,1495–1524,1593–1605`）。落盘成功后宝箱和祭坛按坐标防重，但续局丢失金币、材料及祭坛加攻，献祭扣掉的 25 金仍在账上。存档失败未检查，重启可能重开交互。将领取、扣款、收益与清房记录原子提交，失败恢复旧状态并提示重试。
- **结算失败仍可离场**（`inventory_manager.gd:271–279`，`dungeon_scene.gd:520,1536–1543,1560–1590`，`main.gd:374–377`）。管理器已回滚，场景却锁定结束、显示已耗卡入账并允许销毁。失败时保留冻结的结算参数，按原 run_id 重试，成功后才开放返回。
- **溅射删数组可越界**（`dungeon_scene.gd:1121,1146–1154,1243–1257`）。「渣男」按旧长度正序遍历，击杀后下一次读取 enemies[j] 可越界，主目标死亡还会误跳过补位者。按对象排除主目标，用本局 RNG 无放回抽取至多三个存活目标，延迟移除。氢弹连杀也应在伤害队列排空后只判一次清房（1280–1303）。
- **同一击可突破 Boss 5%**（`dungeon_scene.gd:1176–1199`，`combat_math.gd:259–278,296–301`）。燃烧中的未冰冻 Boss 同一击先冰冻再触发电火花，两次调用各扣 5%，合计 10%。按命中事件和目标汇总百分比伤害后统一限幅，普通攻击另算。

### P1

- **续局重置战斗状态**（`dungeon_scene.gd:132,153–187,590–602,1451–1459,1593–1615`）。房间坐标可恢复，但角色满血回房心，未清房重刷，探索计数、复活次数和随机序列重置。统一恢复同一检查点的安全位置、血量、复活标记、已访集、敌人、计数器与 RNG 状态。
- **元素触发不一致**（`dungeon_scene.gd:1203–1219,1338–1339,1773–1774`，`data/affixes.json:1015–1024`）。电火花单独装备也会主动掷感电。感电扩散每帧包含自身，可持续刷新，且忽略反应返回的伤害。区分施加与反应，排除源对象，按触发事件传播，全屏与扩散共用反应结算并防递归。
- **Space 冲突及摇杆残留风险**（`project.godot:62–65`，`dungeon_scene.gd:55–58,381–421,871–878,1712–1738`）。Space 先被交互消费，普通按下无法冲刺。拆为 E 交互、Space 冲刺并过滤回响。触控按钮在桌面也显示，摇杆超过死区会覆盖键盘，失焦或 GUI 截获松手可能卡方向。按输入设备显示，按横屏安全区锚定，在取消、失焦、弹窗时复位。真机验证双指移动加交互及鼠标点击后按空格。

主射、箭塔、分裂、敌弹与 Boss 齐射均先查余量（`dungeon_scene.gd:975–979,1014–1015,1157–1164,1400–1416`，`combat_math.gd:334–346`），未见突破 120 发或分裂深度 2。投射物及特效均收集索引后逆序删除（`dungeon_scene.gd:1073–1078`，`vfx_player.gd:137–179`）。建议补测 119 发再分裂、连续续局两次、献祭与结算写盘失败、溅射连杀和同击双反应。未执行引擎或真机回归。
