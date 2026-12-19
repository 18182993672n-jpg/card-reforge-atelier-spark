"""Validate the five Godot data files against architecture v1.0 and Appendix A."""

import json
import math
import random
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "game" / "data"
GDD = ROOT / "game" / "docs" / "gdd_v02_reference.md"
DRAWS = 100_000
SEED = 20261212
TOLERANCE = 0.008  # Absolute probability, i.e. 0.8 percentage points.

POLARITY_WEIGHTS = {"positive": 0.50, "negative": 0.20, "chaos": 0.30}
CATEGORY_WEIGHTS = {
    "positive": {"stat": 0.30, "effect": 0.30, "mechanic": 0.20, "meta": 0.10, "fun": 0.10},
    "negative": {"stat": 0.30, "effect": 0.30, "mechanic": 0.20, "meta": 0.10, "fun": 0.10},
    "chaos": {"mechanic": 0.50, "meta": 0.30, "fun": 0.20},
}
BUCKET_COUNTS = {
    ("positive", "stat"): 36, ("positive", "effect"): 20,
    ("positive", "mechanic"): 22, ("positive", "meta"): 5, ("positive", "fun"): 12,
    ("negative", "stat"): 36, ("negative", "effect"): 9,
    ("negative", "mechanic"): 15, ("negative", "meta"): 5, ("negative", "fun"): 10,
    ("chaos", "mechanic"): 10, ("chaos", "meta"): 2, ("chaos", "fun"): 1,
}
SECTIONS = {
    "1.1": ("positive", "stat"), "1.2": ("positive", "effect"),
    "1.3": ("positive", "mechanic"), "1.4": ("positive", "meta"),
    "1.5": ("positive", "fun"), "2.1": ("negative", "stat"),
    "2.2": ("negative", "effect"), "2.3": ("negative", "mechanic"),
    "2.4": ("negative", "meta"), "2.5": ("negative", "fun"),
    "3.1": ("chaos", "mechanic"), "3.2": ("chaos", "meta"), "3.3": ("chaos", "fun"),
}
STAT_FIELDS = {
    "攻击": ("attack", "攻击力"), "血量": ("max_hp", "血量上限"),
    "减伤": ("damage_reduction", "减伤"), "受到伤害": ("damage_taken", "受到伤害"),
    "攻速": ("attack_speed", "攻速"), "移速": ("move_speed", "移速"),
    "吸血": ("lifesteal", "吸血"), "暴击伤害": ("crit_damage", "暴击伤害"),
    "暴击率": ("crit_rate", "暴击率"), "闪避率": ("evasion", "闪避率"),
}
EFFECT_GROUPS = {
    "效果 1 燃烧": "burn", "效果 2 中毒": "poison", "效果 3 冰冻": "freeze",
    "效果 4 感电": "shock", "效果 5 连击": "combo", "萎缩": "atrophy",
    "压制": "suppression", "创伤": "trauma",
}
AFFIX_FIELDS = """
    id name polarity category sub_group phase implemented trigger target description
    flavor_text params exclusive_groups tags value_score
"""
TRIGGERS = set("""
    passive_stat on_attack on_hit on_hurt on_kill on_status_applied on_room_enter
    on_battle_start on_battle_end on_forge_apply passive_meta passive_combat special_fun
""".split())
TARGETS = {"player", "enemy", "card", "shop", "room", "room_enemies", "nearby_enemies"}
PHASES = {"P0", "P1", "P2"}
SNAKE_CASE = re.compile(r"[a-z][a-z0-9]*(?:_[a-z0-9]+)*")
STAT_LINE = re.compile(r"^- \*\*T([1-4])（[^）]+）\*\*：(.+)$")
STAT_NAME = re.compile(r"^(.+?)([+-])(\d+)%$")
ITEM_LINE = re.compile(r"^\s*- \x60([^\x60]+)\x60：(.+)$")

IMMEDIATE = {
    "tech_bro": ("科技哥", "card", {"kind": "expand_slots", "add_slots": 3}),
    "fail_exam": ("挂科", "card", {
        "kind": "remove_other_affix_or_slot", "remove_affixes": 1,
        "remove_empty_slots_if_no_other_affixes": 1, "exclude_current_slot": True,
        "keep_reforges": True, "min_slots": 1,
    }),
    "retake_course": ("重修", "card", {
        "kind": "reset_other_affixes", "keep_current_affix": True,
        "preserve_slot_count": True, "reset_reforges_to": "blank_card_defaults",
        "reforge_cost_multiplier_add": 1,
    }),
    "blind_date": ("相亲", "player", {
        "kind": "gold_or_battle_penalty", "gold_cost": 50,
        "pending_battle_penalty": {
            "id": "blind_date_penalty", "stat_mult": -0.50, "remaining_battles": 1,
        },
    }),
    "short_holiday": ("小长假", "shop", {
        "kind": "shop_modifier", "customer_spawn_rate_mult": -0.20, "duration_sec": 1800,
    }),
}

# Required fields for each P0 dispatcher. Status application has additional
# branches according to its trigger and the presence of a follow-up.
P0_PARAMS = {
    "apply_status": "status chance",
    "apply_status_after_hits": "status chance hits",
    "status_kill_burst": "required_status damage_source max_hp_damage_pct apply_status",
    "heal_from_status_target_damage": "required_status interval_sec healing_ratio",
    "spread_status_in_radius": "status radius allow_recursive_spread",
    "status_combo": "applied_status requires_status max_hp_damage_pct remove_statuses block_statuses block_duration_sec",
    "stat_per_affix": "stat polarity mode value_per_affix",
    "stat_per_living_enemy": "stat mode value_per_enemy",
    "temporary_stat_modifiers": "duration_sec modifiers",
    "damage_per_distinct_status": "statuses value_per_status",
    "stat_while_moving": "stat mode value",
    "set_effect_proc_chance": "chance",
    "stat_per_explored_room": "stat mode value_per_room count_unique_rooms",
    "card_valuation_multiplier": "card_value_mult",
    "battle_reward_multiplier": "multiplier resources",
    "rare_drop_chance_bonus": "chance_bonus",
    "battle_investment": "gold_cost stat_group stat_pct victory_gold skip_if_unaffordable",
    "appearance_and_stats": "appearance_id modifiers",
    "timed_max_hp_loss": "max_hp_damage_pct_per_tick tick_interval_sec duration_sec",
    "max_hp_loss_while_stationary": "max_hp_damage_pct_per_tick tick_interval_sec",
    "stack_room_enemy_stat": "stat mode value_per_kill max_value",
    "enemy_dodge_chance": "chance",
    "incoming_hit_damage_multiplier": "multiplier",
    "attacker_specific_damage_penalty": "requires_direct_hit damage_multiplier duration_sec visual_text visual_color sound_id",
    "random_attack_damage_multiplier": "outcomes",
    "stat_modifiers": "modifiers",
    "random_room_stat": "stat_group mode duration outcomes",
    "cyclic_room_stat": "stat mode rooms_per_step values",
    "material_drop_and_enemy_stat": "enemy_modifier drop_chance materials",
    "material_result_multiplier": "victory_multiplier non_victory_multiplier",
}
CORE_FOLLOW_UPS = {
    "放火烧山": {"max_stacks": 5, "stack_on_hit_if_active": True},
    "艺术家": {"follow_up": {
        "kind": "spread_status_on_kill", "trigger": "on_kill", "target": "nearby_enemies",
        "copy_stacks": True, "radius": 128,
    }},
    "氢弹": {"required_status": "burn", "damage_source": "status_tick",
             "max_hp_damage_pct": 0.20, "apply_status": {"status": "poison", "stacks": 2, "max_stacks": 2}},
    "鸟嘴医生": {"follow_up": {
        "kind": "spread_status_over_time", "target": "room_enemies", "interval_sec": 2,
        "targets_per_interval": 1,
    }},
    "绝命毒师": {"while_active": {"accuracy_pct": -0.50, "attack_pct": -0.20}},
    "医生": {"required_status": "poison", "interval_sec": 5, "healing_ratio": 0.10},
    "暴风雪，赐予我力量！": {"status": "freeze", "hits": 10, "chance": 0.50},
    "水蒸气": {"follow_up": {
        "kind": "status_combo", "trigger": "on_status_applied", "requires_status": "burn",
        "max_hp_damage_pct": 0.05, "accuracy_pct": -0.20, "debuff_duration_sec": 2,
    }},
    "我超，冰！": {"follow_up": {
        "kind": "status_combo", "trigger": "on_status_applied", "requires_status": "poison",
        "target": "nearby_enemies", "radius": 128, "allow_recursive_spread": False,
        "statuses": [{"status": "freeze", "stacks": 1}, {"status": "poison", "stacks": 1}],
    }},
    "天雷滚滚我好怕怕": {"status": "shock", "hits": 10, "chance": 0.50},
    "电火花": {"applied_status": "shock", "requires_status": "burn", "max_hp_damage_pct": 0.20,
             "remove_statuses": ["shock", "burn"], "block_statuses": ["burn", "shock"], "block_duration_sec": 5},
}
CORE_ROUTES = {
    "氢弹": ("on_kill", "status_kill_burst"),
    "医生": ("passive_combat", "heal_from_status_target_damage"),
    "暴风雪，赐予我力量！": ("on_hit", "apply_status_after_hits"),
    "天雷滚滚我好怕怕": ("on_hit", "apply_status_after_hits"),
    "头痒痒的，感觉...卧槽好麻": ("on_status_applied", "spread_status_in_radius"),
    "电火花": ("on_status_applied", "status_combo"),
}
PARAM_FLAGS = set("""
    stack_on_hit_if_active copy_stacks allow_recursive_spread refresh_on_attack
    first_attack_per_room inherit_numeric_stats activate_on_next_attack guaranteed_crit
    lifesteal count_unique_rooms skip_if_unaffordable requires_lifesteal exclude_current_slot
    keep_reforges keep_current_affix preserve_slot_count taunt_all requires_direct_hit
    forfeit_rewards_on_failure player_wall_phasing enemy_wall_phasing
""".split())
PARAM_COUNTS = set("""
    max_stacks stacks targets_per_interval hits starting_hits additional_hits_per_attack
    projectiles starting_projectiles additional_projectiles_per_attack additional_stacks
    min_stack_cap max_uses kills targets add_slots gold_cost victory_gold max_tamed
    max_triggers_per_expedition kills_per_check hits_received_per_check offset_tiles
    remove_affixes remove_empty_slots_if_no_other_affixes min_slots remaining_battles
    max_hp max_uncollected rooms_per_step materials
""".split())


class ValidationError(ValueError):
    pass


def require(condition, message):
    if not condition:
        raise ValidationError(message)


def is_number(value):
    return type(value) in (int, float) and math.isfinite(value)


def is_id(value):
    return isinstance(value, str) and SNAKE_CASE.fullmatch(value) is not None


def number(value, minimum, maximum, at):
    require(is_number(value) and minimum <= value <= maximum, f"{at}: invalid number {value!r}")


def fields(value, required, at, *, exact=True):
    require(isinstance(value, dict), f"{at}: expected object")
    expected = set(required.split()) if isinstance(required, str) else set(required)
    missing = expected - value.keys()
    extra = value.keys() - expected if exact else set()
    require(not (missing or extra), f"{at}: missing {sorted(missing)}, unexpected {sorted(extra)}")


def values(actual, expected, at, *, exact=True):
    if isinstance(expected, dict):
        fields(actual, expected, at, exact=exact)
        for key, value in expected.items():
            values(actual[key], value, f"{at}.{key}")
    elif isinstance(expected, list):
        require(isinstance(actual, list) and len(actual) == len(expected), f"{at}: incorrect array length")
        for index, (item, value) in enumerate(zip(actual, expected)):
            values(item, value, f"{at}[{index}]")
    else:
        valid_type = is_number(actual) if is_number(expected) else type(actual) is type(expected)
        require(valid_type and actual == expected, f"{at}: expected {expected!r}, got {actual!r}")


def read_json(name):
    def unique_object(pairs):
        obj = {}
        for key, value in pairs:
            require(key not in obj, f"{name}: duplicate JSON key {key!r}")
            obj[key] = value
        return obj

    def reject_constant(token):
        raise ValidationError(f"{name}: invalid JSON number {token}")

    return json.loads(
        (DATA / name).read_text(encoding="utf-8"),
        object_pairs_hook=unique_object,
        parse_constant=reject_constant,
    )


def appendix_entries():
    text = GDD.read_text(encoding="utf-8")
    _, found, appendix = text.partition("## 附录 A：")
    require(found, "GDD: missing Appendix A")
    entries = {}
    section = None
    group = None

    def add(name, info):
        key = (*section, name)
        require(key not in entries, f"GDD: duplicate entry {key}")
        entries[key] = info

    for line in appendix.splitlines():
        header = re.match(r"^#### ([123]\.[1-5]) ", line)
        if header:
            section = SECTIONS.get(header[1])
            group = None
        if section is None:
            continue
        category = section[1]
        stat_line = STAT_LINE.fullmatch(line)
        if stat_line and category == "stat":
            tier, names = stat_line.groups()
            for name in names.split("，"):
                match = STAT_NAME.fullmatch(name)
                require(match, f"GDD: invalid stat entry {name}")
                label, sign, magnitude = match.groups()
                stat, display_label = STAT_FIELDS[label]
                change = "提升" if sign == "+" else "降低"
                add(name, {
                    "description": f"{display_label}{change} {magnitude}%",
                    "flavor_text": "", "sub_group": f"tier_{tier}",
                    "params": {"stat": stat, "mode": "add_pct", "value": int(sign + magnitude) / 100},
                })
            continue
        effect = re.fullmatch(r"- \*\*(.+?)\*\*：", line)
        if effect and category == "effect":
            effect_name = effect[1].split("（", 1)[0]
            require(effect_name in EFFECT_GROUPS, f"GDD: unknown effect group {effect_name}")
            group = EFFECT_GROUPS[effect_name]
        item = ITEM_LINE.fullmatch(line)
        if item:
            name, content = item.groups()
            description, _, flavor = content.partition("——")
            add(name, {"description": description, "flavor_text": flavor, "sub_group": group or category})

    require(Counter(key[:2] for key in entries) == BUCKET_COUNTS, "GDD: Appendix A counts differ from the 183-entry contract")
    return entries


def validate_id_list(items, at, *, allow_empty=False):
    require(isinstance(items, list) and (allow_empty or items), f"{at}: expected string ID array")
    require(all(is_id(item) for item in items), f"{at}: invalid ID")
    require(len(set(items)) == len(items), f"{at}: duplicate ID")


def validate_params(params, statuses, stat_names, at):
    for key, value in params.items():
        field = f"{at}.{key}"
        if key in PARAM_FLAGS:
            require(type(value) is bool, f"{field}: expected boolean")
        elif key in PARAM_COUNTS:
            require(type(value) is int and value > 0, f"{field}: expected positive integer")
        elif key in {"follow_up", "apply_status", "while_active", "pending_battle_penalty", "enemy_modifier"}:
            require(isinstance(value, dict) and value, f"{field}: expected parameter object")
            validate_params(value, statuses, stat_names, field)
        elif key == "modifiers":
            require(isinstance(value, list) and value, f"{field}: expected stat modifier array")
            for modifier in value:
                require(isinstance(modifier, dict), f"{field}: expected stat modifier object")
                fields(modifier, "stat mode value" if "stat" in modifier else "stat_group mode value", field)
                validate_params(modifier, statuses, stat_names, field)
        elif key == "statuses" and isinstance(value, list) and value and isinstance(value[0], dict):
            for status in value:
                fields(status, "status stacks", field)
                validate_params(status, statuses, stat_names, field)
        elif key in {"statuses", "remove_statuses", "block_statuses", "resources", "polarities", "categories"}:
            allowlists = {
                "resources": {"gold", "materials"}, "polarities": set(POLARITY_WEIGHTS),
                "categories": {category for _, category in BUCKET_COUNTS},
            }
            validate_id_list(value, field)
            require(set(value) <= allowlists.get(key, statuses), f"{field}: unknown reference")
        elif key == "outcomes":
            require(isinstance(value, list) and value, f"{field}: expected outcome array")
            for outcome in value:
                require(isinstance(outcome, dict), f"{field}: expected outcome object")
                fields(outcome, "chance value" if "value" in outcome else "chance multiplier", field)
                validate_params(outcome, statuses, stat_names, field)
            require(math.isclose(sum(outcome["chance"] for outcome in value), 1.0),
                    f"{field}: outcome probabilities must sum to 1")
        elif key == "values":
            require(isinstance(value, list) and value and all(map(is_number, value)),
                    f"{field}: expected numeric array")
        elif key in {"chance", "chance_bonus", "drop_chance"}:
            number(value, 0, 1, field)
        elif key == "stat":
            require(isinstance(value, str) and value in stat_names, f"{field}: unknown stat {value!r}")
        elif key in {"status", "applied_status", "required_status", "requires_status"}:
            require(isinstance(value, str) and value in statuses, f"{field}: unknown status {value!r}")
        elif key == "stat_group":
            require(value in ("numeric", "mechanic"), f"{field}: unknown stat group {value!r}")
        elif key == "mode":
            require(value == "add_pct", f"{field}: unknown stat mode {value!r}")
        elif key.endswith(("_sec", "_pct", "_per_sec", "_per_tick", "_multiplier", "_mult", "_ratio")) or key.startswith("value_") or key in {
            "value", "multiplier", "radius", "stat_pct", "max_value", "reforge_cost_multiplier_add",
        }:
            require(is_number(value), f"{field}: expected a finite number")
            if key.endswith("_sec") or key == "radius":
                require(value > 0, f"{field}: expected a positive value")
        else:
            require(is_number(value) or isinstance(value, (bool, str)), f"{field}: invalid parameter")


def compatible(candidate, other_affixes, allow_duplicate=False):
    groups = set(candidate["exclusive_groups"])
    return all(
        (allow_duplicate or candidate["id"] != other["id"])
        and groups.isdisjoint(other["exclusive_groups"])
        for other in other_affixes
    )


def validate_affixes(config, combat):
    fields(config, "schema_version roll_weights affixes", "affixes.json")
    require(type(config["schema_version"]) is int and config["schema_version"] == 1, "affixes.json: schema_version must be 1")
    weights = config["roll_weights"]
    values(weights, {"polarity": POLARITY_WEIGHTS, "category_by_polarity": CATEGORY_WEIGHTS}, "roll_weights")
    expected = appendix_entries()
    entries = config["affixes"]
    require(isinstance(entries, list) and len(entries) == 183, "affixes: expected 183 entries")

    ids = {}
    seen = set()
    pools = defaultdict(list)
    groups = defaultdict(set)
    active_tags = set()
    stat_names = set(combat["player_base"]) | {"damage_taken"}
    statuses = set(combat["statuses"])
    for affix in entries:
        fields(affix, AFFIX_FIELDS, "affix")
        aid = affix["id"]
        require(is_id(aid) and aid not in ids, f"affixes: invalid or duplicate ID {aid!r}")
        ids[aid] = affix
        for key in ("name", "description", "flavor_text", "polarity", "category", "sub_group", "phase", "trigger", "target"):
            require(isinstance(affix[key], str), f"{aid}.{key}: expected string")
        bucket = (affix["polarity"], affix["category"])
        name = affix["name"]
        source_key = (*bucket, name)
        require(source_key in expected and source_key not in seen, f"{aid}: unknown or duplicate Appendix A entry {source_key}")
        seen.add(source_key)
        values(affix, expected[source_key], aid, exact=False)

        phase = affix["phase"]
        stage2_impl = {'programmer', 'product_manager', 'mushroom_lover', 'bold_werewolf', 'i_choose_you', 'watermelon_ambush', 'bloom_everywhere', 'true_love', 'magnet', 'kung_fu', 'cao_bandit', 'easy_class', 'empty_city', 'wei_di'}
        expected_impl = (phase == "P0") or (aid in stage2_impl)
        require(phase in PHASES and affix["implemented"] is expected_impl, f"{aid}: phase/implemented mismatch")
        require(affix["trigger"] in TRIGGERS and affix["target"] in TARGETS, f"{aid}: invalid trigger or target")
        validate_id_list(affix["tags"], f"{aid}.tags")
        validate_id_list(affix["exclusive_groups"], f"{aid}.exclusive_groups", allow_empty=True)
        for group in affix["exclusive_groups"]:
            groups[group].add(aid)

        score = affix["value_score"]
        require(is_number(score) and (bucket[0] != "positive" or score > 0), f"{aid}.value_score: invalid score")
        must_be_p0 = bucket[1] == "stat" or bucket in {("positive", "meta"), ("negative", "meta")}
        core_effect = bucket == ("positive", "effect") and affix["sub_group"] in statuses
        require(phase == "P0" or not (must_be_p0 or core_effect), f"{aid}: required in the P0 pool")

        params = affix["params"]
        require(isinstance(params, dict) and params, f"{aid}.params: expected nonempty object")
        if bucket[1] == "stat":
            require(affix["trigger"] == "passive_stat" and affix["target"] == "player", f"{aid}: incorrect stat routing")
        else:
            require(is_id(params.get("kind")), f"{aid}.params.kind: expected dispatcher ID")
            if phase == "P0" and aid not in IMMEDIATE:
                require(params["kind"] in P0_PARAMS, f"{aid}.params: unsupported P0 dispatcher")
                fields(params, P0_PARAMS[params["kind"]], f"{aid}.params", exact=False)
        validate_params(params, statuses, stat_names, f"{aid}.params")
        if core_effect:
            trigger, kind = CORE_ROUTES.get(name, ("on_attack", "apply_status"))
            require(affix["trigger"] == trigger and params["kind"] == kind, f"{aid}: incorrect elemental routing")
            if kind in {"apply_status", "apply_status_after_hits", "spread_status_in_radius"}:
                values(params, {"status": affix["sub_group"]}, f"{aid}.params", exact=False)
            if kind == "apply_status":
                values(params, {"chance": 0.50}, f"{aid}.params", exact=False)
        if name in CORE_FOLLOW_UPS:
            values(params, CORE_FOLLOW_UPS[name], f"{aid}.params", exact=False)
        if phase == "P0":
            pools[bucket].append(affix)
            active_tags.update(affix["tags"])

    require(seen == set(expected) and Counter(key[:2] for key in seen) == BUCKET_COUNTS, "affixes: incomplete Appendix A catalog")
    require(set(pools) == set(BUCKET_COUNTS) and sum(map(len, pools.values())) >= 90,
            "affixes: need at least 90 active P0 entries with all 13 buckets populated")
    immediate_ids = {aid for aid, affix in ids.items() if affix["trigger"] == "on_forge_apply"}
    require(immediate_ids == set(IMMEDIATE), "affixes: incorrect on_forge_apply ID set")
    for aid, (name, target, params) in IMMEDIATE.items():
        values(ids[aid], {"name": name, "target": target, "phase": "P0", "params": params}, aid, exact=False)

    for aid, name in {"programmer": "程序猿", "product_manager": "产品经理"}.items():
        require(aid in ids, f"affixes: missing {aid}")
        values(ids[aid], {"name": name, "exclusive_groups": ["dev_vs_pm"]}, aid, exact=False)
    require(groups["dev_vs_pm"] == {"programmer", "product_manager"}, "dev_vs_pm: incorrect group membership")
    for group, members in groups.items():
        require(len(members) >= 2, f"{group}: exclusive group has no counterpart")
        for aid in members:
            for partner in members - {aid}:
                require(not compatible(ids[aid], (ids[partner],), allow_duplicate=True),
                        f"{group}: asymmetric exclusion for {aid} and {partner}")
    example = pools[("positive", "stat")][0]
    require(not compatible(example, (example,)) and compatible(example, (example,), allow_duplicate=True),
            "affixes: duplicate exclusion check failed")
    return entries, weights, pools, active_tags, len(groups)


def validate_asset_folder(folder, parent, at):
    require(isinstance(folder, str), f"{at}: invalid sprite_folder")
    parts = folder.split("/")
    require(len(parts) == 2 and parts[0] == parent and parts[1] not in {"", ".", ".."}
            and "\\" not in folder, f"{at}: expected a workspace-relative folder under {parent}")
    directory = ROOT.joinpath(*parts)
    require(directory.is_dir() and any(p.is_file() for p in directory.glob("*.png")),
            f"{at}: missing asset folder or PNG sprites at {folder}")
    return parts[1]


def validate_cards(config):
    fields(config, "blank_cards forge_rules economy_defaults valuation master_plate", "cards.json")
    cards = config["blank_cards"]
    require(isinstance(cards, list) and len(cards) == 3, "blank_cards: expected three card types")
    specs = {"light_3": (3, 40, 12), "standard_5": (5, 90, 18), "heavy_8": (8, 180, 26)}
    seen = set()
    for card in cards:
        fields(card, "id name slots price reforge_cost base_reforges_per_slot dangerous_reforges_per_slot dangerous_break_chances", "blank_cards[]")
        cid = card["id"]
        require(is_id(cid) and cid in specs and cid not in seen, f"blank_cards: invalid or duplicate ID {cid!r}")
        seen.add(cid)
        require(isinstance(card["name"], str) and card["name"], f"{cid}.name: expected display name")
        slots, price, cost = specs[cid]
        values(card, {
            "slots": slots, "price": price, "reforge_cost": cost,
            "base_reforges_per_slot": 3, "dangerous_reforges_per_slot": 3,
            "dangerous_break_chances": [0.20, 0.45, 0.75],
        }, cid, exact=False)

    rules = config["forge_rules"]
    fields(rules, "auto_fill_initial_slots reforge_mode enable_dangerous_reforge max_total_slots max_expand_triggers_per_card allow_duplicate_affix_on_card", "forge_rules")
    require(type(rules["auto_fill_initial_slots"]) is bool, "forge_rules.auto_fill_initial_slots: expected boolean")
    require(rules["reforge_mode"] in ("overwrite", "preview_confirm"), "forge_rules.reforge_mode: unsupported mode")
    require(type(rules["enable_dangerous_reforge"]) is bool, "forge_rules.enable_dangerous_reforge: expected boolean")
    values(rules, {
        "max_total_slots": 14,
        "max_expand_triggers_per_card": 2, "allow_duplicate_affix_on_card": False,
    }, "forge_rules", exact=False)
    values(config["master_plate"], {
        "enabled": True, "craft_material_cost": 3, "replica_material_cost": 2, "max_copies": 6,
    }, "master_plate")
    values(config["economy_defaults"], {
        "starting_gold": 160, "starting_materials": 0, "recycle_refund_ratio": 0.35,
        "bankruptcy_free_card_type": "light_3", "max_equipped_cards_p0": 1,
    }, "economy_defaults")
    values(config["valuation"], {
        "base_cost_multiplier": 1.0, "score_to_gold": 1.5, "min_card_value": 15, "max_price_ratio": 2.5,
    }, "valuation")


def validate_shop(config, active_tags):
    fields(config, "shelf_count arrival_interval_sec max_concurrent_customers browse_duration_sec customer_archetypes", "shop_config.json")
    values(config, {
        "shelf_count": 6, "arrival_interval_sec": [6.0, 11.0],
        "max_concurrent_customers": 4, "browse_duration_sec": [2.5, 4.5],
    }, "shop_config", exact=False)
    archetypes = config["customer_archetypes"]
    require(isinstance(archetypes, list) and len(archetypes) >= 5, "customer_archetypes: expected at least five types")
    ids, names = set(), set()
    for customer in archetypes:
        fields(customer, "id name preferred_tags budget_range price_sensitivity base_buy_likelihood sprite_folder sprite_prefix", "customer_archetypes[]")
        cid, name = customer["id"], customer["name"]
        require(is_id(cid) and cid not in ids, f"customers: invalid or duplicate ID {cid!r}")
        require(isinstance(name, str) and name and name not in names, f"{cid}.name: invalid or duplicate name")
        ids.add(cid)
        names.add(name)
        validate_id_list(customer["preferred_tags"], f"{cid}.preferred_tags")
        require(set(customer["preferred_tags"]) <= active_tags, f"{cid}: preferences must reference active P0 tags")
        budget = customer["budget_range"]
        require(isinstance(budget, list) and len(budget) == 2 and all(type(v) is int for v in budget)
                and 0 < budget[0] <= budget[1], f"{cid}.budget_range: expected ordered positive integer limits")
        number(customer["price_sensitivity"], 0, math.inf, f"{cid}.price_sensitivity")
        number(customer["base_buy_likelihood"], 0, 1, f"{cid}.base_buy_likelihood")
        validate_asset_folder(customer["sprite_folder"], "角色设计资产", cid)
    require({"火焰狂热者", "冰雷控场师", "数值党土豪", "整活乐子人", "节俭新手"} <= names,
            "customer_archetypes: missing required archetypes")
    return len(archetypes)


def validate_combat(config):
    fields(config, "player_base stat_groups statuses guardrails dungeon themes", "combat_config.json")
    values(config["player_base"], {
        "max_hp": 100, "attack": 16, "attack_speed": 1.5, "move_speed": 190,
        "crit_rate": 0.10, "crit_damage": 1.5, "damage_reduction": 0.0, "evasion": 0.0, "lifesteal": 0.0,
    }, "player_base")
    values(config["stat_groups"], {
        "numeric": ["attack", "max_hp", "crit_damage", "attack_speed", "move_speed"],
        "mechanic": ["damage_reduction", "lifesteal", "crit_rate", "evasion"],
    }, "stat_groups")
    dot = {"duration_sec": 5, "tick_interval_sec": 1, "refresh_on_reapply": True}
    enemy_dot = {**dot, "target": "enemy", "max_hp_damage_pct_per_tick": 0.02, "default_max_stacks": 1}
    values(config["statuses"], {
        "burn": {"name": "燃烧", **enemy_dot},
        "poison": {"name": "中毒", **enemy_dot},
        "freeze": {"name": "冰冻", "target": "enemy", "duration_sec": 2, "immobilize": True,
                   "max_hp_damage_pct_on_apply": 0.05, "after_expiry": {"duration_sec": 5, "move_speed_pct": -0.20}},
        "shock": {"name": "感电", "target": "enemy", "duration_sec": 5, "move_speed_pct": -0.20,
                  "attack_speed_pct": -0.20, "damage_taken_pct": 0.10, "refresh_on_reapply": True},
        "atrophy": {"name": "萎缩", "target": "player", "max_hp_damage_pct_per_tick": 0.05, **dot},
        "suppression": {"name": "压制", "target": "player", "duration_sec": 5, "stats": ["attack", "attack_speed"],
                        "positive_bonus_multiplier": 0.50, "affects_base_stats": False, "refresh_on_reapply": True},
        "trauma": {"name": "创伤", "target": "player", "duration_sec": 5, "damage_taken_pct": 0.25,
                   "refresh_on_reapply": True},
    }, "statuses")
    values(config["guardrails"], {
        "damage_reduction_cap": 0.90, "evasion_cap": 0.90, "attack_speed_multiplier_cap": 5.0,
        "projectile_split_max_depth": 2, "max_active_projectiles": 120, "boss_percent_hp_damage_cap": 0.05,
    }, "guardrails")
    values(config["dungeon"], {"room_count": 6, "branch_rate": 0.35}, "dungeon")
    fields(config["themes"], "forest mine", "combat_config.themes")


def validate_monsters(config):
    fields(config, "monsters", "monsters.json")
    monsters = config["monsters"]
    require(isinstance(monsters, list) and len(monsters) >= 13, "monsters: expected at least 13 entries")
    counts, p0 = Counter(), []
    ids, folders = set(), set()
    for monster in monsters:
        fields(monster, "id name biome behavior phase is_boss sprite_folder stats rewards", "monsters[]")
        mid = monster["id"]
        require(is_id(mid) and mid not in ids, f"monsters: invalid or duplicate ID {mid!r}")
        ids.add(mid)
        name, biome, behavior, phase = (monster[k] for k in ("name", "biome", "behavior", "phase"))
        require(isinstance(name, str) and name and biome in ("forest", "mine"), f"{mid}: invalid name or biome")
        require(behavior in ("melee_chase", "ranged_shooter", "boss") and isinstance(phase, str) and phase in PHASES,
                f"{mid}: invalid behavior or phase")
        require(monster["is_boss"] is (behavior == "boss"), f"{mid}: inconsistent boss flag")
        counts["boss" if monster["is_boss"] else biome] += 1
        folder = validate_asset_folder(monster["sprite_folder"], "怪物设计资产", mid)
        require(folder not in folders, f"{mid}: duplicated monster asset folder")
        folders.add(folder)

        stats = monster["stats"]
        fields(stats, "max_hp attack attack_speed move_speed attack_range"
               + (" projectile_speed" if behavior == "ranged_shooter" else ""), f"{mid}.stats")
        for stat, value in stats.items():
            number(value, 0, math.inf, f"{mid}.stats.{stat}")
            require(value > 0 or stat == "move_speed", f"{mid}.stats.{stat}: expected positive stat")
        rewards = monster["rewards"]
        fields(rewards, "gold materials", f"{mid}.rewards")
        require(all(type(value) is int and value >= 0 for value in rewards.values()), f"{mid}: invalid rewards")

        if phase == "P0":
            p0.append((mid, biome, behavior, folder))
        if folder == "2.2.13Boss一":
            require(monster["is_boss"] and biome == "forest", f"{mid}: expected forest deer boss")

    minimum = {"forest": 6, "mine": 6, "boss": 1}
    require(all(counts[key] >= value for key, value in minimum.items()), "monsters: incomplete biome pools")
    require("2.2.13Boss一" in folders, "monsters: missing forest deer boss")
    require(p0 == [
        ("forest_slime", "forest", "melee_chase", "2.2.1森林怪兽一"),
        ("forest_spore", "forest", "ranged_shooter", "2.2.3森林怪兽三"),
    ], "monsters: expected the forest slime and spore as the two P0 monsters")
    forest = [m["id"] for m in monsters if m["biome"] == "forest" and not m["is_boss"]]
    require(forest[:2] == [item[0] for item in p0], "monsters: P0 entries must lead the forest pool")
    return counts


def final_pool(polarity, category, categories, pools, global_pool):
    """Check the selected bucket, then same-polarity buckets, then the global pool."""
    pool = pools.get((polarity, category))
    if pool:
        return pool
    for alternate in categories[polarity]:
        if alternate != category:
            pool = pools.get((polarity, alternate))
            if pool:
                return pool
    return global_pool


def test_fallbacks(categories, pools):
    # One representative per surviving bucket suffices to exercise every
    # availability pattern after card duplicates and exclusions are filtered.
    keys = list(BUCKET_COUNTS)
    cases = 0
    for mask in range(1 << len(keys)):
        available = {key: (pools[key][0],) for i, key in enumerate(keys) if mask & (1 << i)}
        global_pool = tuple(item for pool in available.values() for item in pool)
        for polarity, category in keys:
            same_polarity = [key for key in available if key[0] == polarity]
            chosen = (polarity, category)
            if chosen in available:
                expected = available[chosen]
            elif same_polarity:
                priority = list(categories[polarity])
                alternate = min(same_polarity, key=lambda key: priority.index(key[1]))
                expected = available[alternate]
            else:
                expected = global_pool
            require(final_pool(polarity, category, categories, available, global_pool) == expected,
                    f"fallback: incorrect result for {chosen} with availability mask {mask:#x}")
            cases += 1
    return cases


def weighted_pick(weights, rng):
    threshold = rng.random()
    cumulative = 0.0
    for key, weight in weights.items():
        cumulative += weight
        if threshold < cumulative:
            return key
    return key  # Handles floating point rounding at the upper boundary.


def simulate(weights, pools):
    rng = random.Random(SEED)
    polarity_weights = weights["polarity"]
    categories = weights["category_by_polarity"]
    global_pool = tuple(affix for pool in pools.values() for affix in pool)
    hits = Counter()
    fallbacks = 0
    empty = 0
    for _ in range(DRAWS):
        polarity = weighted_pick(polarity_weights, rng)
        category = weighted_pick(categories[polarity], rng)
        pool = final_pool(polarity, category, categories, pools, global_pool)
        if not pool:
            empty += 1
            continue
        selected = rng.choice(pool)
        bucket = (selected["polarity"], selected["category"])
        hits[bucket] += 1
        fallbacks += bucket != (polarity, category)
    require(empty == 0 and fallbacks == 0, f"full P0 simulation: {empty} empty rolls, {fallbacks} fallbacks")

    report = []
    errors = {"polarity": [], "category": []}
    for polarity, expected in POLARITY_WEIGHTS.items():
        total = sum(hits[polarity, category] for category in categories[polarity])
        require(total > 0, f"simulation: no samples for {polarity}")
        observed = total / DRAWS
        errors["polarity"].append(abs(observed - expected))
        report.append(f"  {polarity:<8} {total:>6,} / {DRAWS:,} = {observed:>6.2%} (expected {expected:.0%})")
        for category, expected_category in CATEGORY_WEIGHTS[polarity].items():
            bucket = (polarity, category)
            observed_category = hits[bucket] / total
            errors["category"].append(abs(observed_category - expected_category))
            report.append(f"    {category:<8} {hits[bucket]:>6,} / {total:,} = {observed_category:>6.2%}"
                          f" (expected {expected_category:>3.0%}, P0 {len(pools[bucket])})")
    maxima = {layer: max(deltas) for layer, deltas in errors.items()}
    for layer, delta in maxima.items():
        require(delta <= TOLERANCE, f"simulation: {layer} max deviation {delta * 100:.3f} pp exceeds {TOLERANCE * 100:.1f} pp")
    return report, maxima, empty, fallbacks


def main():
    try:
        combat = read_json("combat_config.json")
        validate_combat(combat)
        affixes, weights, pools, tags, group_count = validate_affixes(read_json("affixes.json"), combat)
        validate_cards(read_json("cards.json"))
        customer_count = validate_shop(read_json("shop_config.json"), tags)
        monster_counts = validate_monsters(read_json("monsters.json"))
        fallback_cases = test_fallbacks(weights["category_by_polarity"], pools)
        report, maxima, empty, fallbacks = simulate(weights, pools)
    except (OSError, ValueError) as error:
        print(f"FAIL: {error}", file=sys.stderr)
        return 1

    phases = Counter(affix["phase"] for affix in affixes)
    print("PASS: all 5 JSON files validated")
    print(f"Appendix A: {len(affixes)} exact entries, {len(pools)} active buckets, "
          f"P0/P1/P2 = {phases['P0']}/{phases['P1']}/{phases['P2']}, "
          f"{len(IMMEDIATE)} immediate affixes, {group_count} symmetric exclusion group")
    print(f"Config: 3 blank cards, {customer_count} customers, {len(combat['statuses'])} statuses, "
          f"forest/mine/boss = {monster_counts['forest']}/{monster_counts['mine']}/{monster_counts['boss']}")
    print(f"Monte Carlo: {DRAWS:,} rolls (seed {SEED})")
    print("\n".join(report))
    print(f"Max absolute deviation: polarity {maxima['polarity'] * 100:.3f} pp, "
          f"category {maxima['category'] * 100:.3f} pp (limit {TOLERANCE * 100:.1f} pp)")
    print(f"Full pool: {empty} empty rolls, {fallbacks} fallbacks, 0 infinite loops.")
    print(f"Fallback stress: {fallback_cases:,} cases passed, including the completely empty pool.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
