extends Node
## S06 数据加载与只读索引缓存 (Autoload: GameData)

const PATH_AFFIXES := "res://data/affixes.json"
const PATH_CARDS := "res://data/cards.json"
const PATH_SHOP := "res://data/shop_config.json"
const PATH_COMBAT := "res://data/combat_config.json"
const PATH_MONSTERS := "res://data/monsters.json"

var is_loaded: bool = false
var affixes_raw: Dictionary = {}
var cards_config: Dictionary = {}
var shop_config: Dictionary = {}
var combat_config: Dictionary = {}
var monsters_config: Dictionary = {}

var affix_by_id: Dictionary = {}
var affixes_by_bucket: Dictionary = {} # key: "polarity:category" -> Array[Dictionary]
var p0_affixes_by_bucket: Dictionary = {}
var blank_cards_by_id: Dictionary = {}
var monsters_by_id: Dictionary = {}


func _ready() -> void:
	reload_all()


func reload_all() -> bool:
	is_loaded = false
	affix_by_id.clear()
	affixes_by_bucket.clear()
	p0_affixes_by_bucket.clear()
	blank_cards_by_id.clear()
	monsters_by_id.clear()

	affixes_raw = _load_json(PATH_AFFIXES)
	cards_config = _load_json(PATH_CARDS)
	shop_config = _load_json(PATH_SHOP)
	combat_config = _load_json(PATH_COMBAT)
	monsters_config = _load_json(PATH_MONSTERS)

	if affixes_raw.is_empty() or cards_config.is_empty() or shop_config.is_empty() or combat_config.is_empty():
		push_error("[GameData] 关键配置文件缺失或解析失败")
		return false

	_index_affixes()
	_index_blank_cards()
	_index_monsters()
	is_loaded = true
	return true


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("[GameData] 找不到 JSON 文件: %s" % path)
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("[GameData] 无法打开 JSON 文件: %s" % path)
		return {}
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("[GameData] JSON 根节点非 Dictionary: %s" % path)
		return {}
	return parsed


func _index_affixes() -> void:
	var list: Array = affixes_raw.get("affixes", [])
	for item in list:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var aid: String = str(item.get("id", ""))
		if aid == "":
			continue
		affix_by_id[aid] = item
		var pol: String = str(item.get("polarity", ""))
		var cat: String = str(item.get("category", ""))
		var key := "%s:%s" % [pol, cat]
		if not affixes_by_bucket.has(key):
			affixes_by_bucket[key] = []
		affixes_by_bucket[key].append(item)
		if bool(item.get("implemented", false)) and str(item.get("phase", "P1")) == "P0":
			if not p0_affixes_by_bucket.has(key):
				p0_affixes_by_bucket[key] = []
			p0_affixes_by_bucket[key].append(item)


func _index_blank_cards() -> void:
	var raw_cards = cards_config.get("blank_cards", [])
	if typeof(raw_cards) == TYPE_ARRAY:
		for item in raw_cards:
			if typeof(item) == TYPE_DICTIONARY:
				var cid: String = str(item.get("id", ""))
				if cid != "":
					blank_cards_by_id[cid] = item
	elif typeof(raw_cards) == TYPE_DICTIONARY:
		for cid in raw_cards.keys():
			blank_cards_by_id[str(cid)] = raw_cards[cid]


func _index_monsters() -> void:
	var raw_monsters = monsters_config.get("monsters", [])
	if typeof(raw_monsters) == TYPE_ARRAY:
		for item in raw_monsters:
			if typeof(item) == TYPE_DICTIONARY:
				var mid: String = str(item.get("id", ""))
				if mid != "":
					monsters_by_id[mid] = item


func get_affix(affix_id: String) -> Dictionary:
	if affix_by_id.has(affix_id):
		return affix_by_id[affix_id].duplicate(true)
	return {}


func get_all_affixes(p0_only: bool = false) -> Array:
	var out: Array = []
	for item in affix_by_id.values():
		if p0_only and not (bool(item.get("implemented", false)) and str(item.get("phase", "")) == "P0"):
			continue
		out.append(item.duplicate(true))
	return out


func get_roll_weights() -> Dictionary:
	return affixes_raw.get("roll_weights", {}).duplicate(true)


func get_bucket_affixes(polarity: String, category: String, p0_only: bool = true) -> Array:
	var key := "%s:%s" % [polarity, category]
	var source_map := p0_affixes_by_bucket if p0_only else affixes_by_bucket
	var items: Array = source_map.get(key, [])
	var out: Array = []
	for item in items:
		out.append(item.duplicate(true))
	return out


func get_blank_card_config(card_type: String) -> Dictionary:
	if blank_cards_by_id.has(card_type):
		return blank_cards_by_id[card_type].duplicate(true)
	return {}


func get_all_blank_cards() -> Array:
	var out: Array = []
	for item in blank_cards_by_id.values():
		out.append(item.duplicate(true))
	out.sort_custom(func(a, b): return int(a.get("slots", a.get("slot_count", 0))) < int(b.get("slots", b.get("slot_count", 0))))
	return out


func get_cheapest_blank_card_price() -> int:
	var best: int = 999999
	for item in blank_cards_by_id.values():
		var price := int(item.get("price", item.get("cost", 40)))
		if price < best:
			best = price
	return best if best < 999999 else 40


func get_forge_rules() -> Dictionary:
	return cards_config.get("forge_rules", {}).duplicate(true)


func get_economy_defaults() -> Dictionary:
	return cards_config.get("economy_defaults", {}).duplicate(true)


func get_valuation_config() -> Dictionary:
	return cards_config.get("valuation", {}).duplicate(true)


func get_shop_config() -> Dictionary:
	return shop_config.duplicate(true)


func get_combat_config() -> Dictionary:
	return combat_config.duplicate(true)


func get_monster(monster_id: String) -> Dictionary:
	if monsters_by_id.has(monster_id):
		return monsters_by_id[monster_id].duplicate(true)
	return {}


func get_p0_monsters() -> Array:
	var out: Array = []
	for m in monsters_by_id.values():
		if str(m.get("phase", "")) == "P0":
			out.append(m.duplicate(true))
	return out
