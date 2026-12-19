class_name CardInstance
extends RefCounted
## 卡牌运行时数据结构与序列化 (S07 / A 系统共享)

const STATE_DRAFTING := "drafting"
const STATE_IN_WAREHOUSE := "in_warehouse"
const STATE_LISTED := "listed"
const STATE_EQUIPPED := "equipped"
const STATE_IN_EXPEDITION := "in_expedition"
const STATE_CONSUMED := "consumed"
const STATE_SOLD := "sold"
const STATE_MASTER_PLATE := "master_plate"

var card_id: String = ""
var card_type: String = "light_3"
var display_name: String = ""
var base_slot_count: int = 3
var base_reforges_per_slot: int = 3
var base_cost: int = 0
var accumulated_cost: int = 0
var reforge_cost_mult: float = 1.0
var expand_trigger_count: int = 0
var replica_remaining: int = 0
var source: String = "original"
var is_starter_grant: bool = false
var state: String = STATE_DRAFTING
var listed_price: int = 0
var shelf_index: int = -1
var estimated_value: int = 0
var rng_seed: int = 0
var created_at_unix: int = 0

## 每个槽位结构:
## { "affix_id": String, "remaining_reforges": int, "dangerous_used": int, "is_extra": bool }
var slots: Array[Dictionary] = []
var roll_history: Array[Dictionary] = []
var pending_preview: Dictionary = {}


static func create_new(
	p_card_id: String,
	p_card_type: String,
	p_display_name: String,
	p_slot_count: int,
	p_base_reforges: int,
	p_base_cost: int,
	p_seed: int,
	p_is_starter: bool = false
) -> CardInstance:
	var card := CardInstance.new()
	card.card_id = p_card_id
	card.card_type = p_card_type
	card.display_name = p_display_name
	card.base_slot_count = p_slot_count
	card.base_reforges_per_slot = p_base_reforges
	card.base_cost = p_base_cost
	card.accumulated_cost = p_base_cost
	card.reforge_cost_mult = 1.0
	card.expand_trigger_count = 0
	card.replica_remaining = 0
	card.source = "starter_grant" if p_is_starter else "original"
	card.is_starter_grant = p_is_starter
	card.state = STATE_DRAFTING
	card.rng_seed = p_seed
	card.created_at_unix = int(Time.get_unix_time_from_system())
	card.slots.clear()
	for i in range(p_slot_count):
		card.slots.append({
			"affix_id": "",
			"remaining_reforges": p_base_reforges,
			"dangerous_used": 0,
			"is_extra": false
		})
	return card


func get_slot_count() -> int:
	return slots.size()


func get_affix_ids() -> Array[String]:
	var result: Array[String] = []
	for slot in slots:
		var aid: String = str(slot.get("affix_id", ""))
		if aid != "":
			result.append(aid)
	return result


func has_affix(affix_id: String) -> bool:
	for slot in slots:
		if str(slot.get("affix_id", "")) == affix_id:
			return true
	return false


func to_dict() -> Dictionary:
	return {
		"card_id": card_id,
		"card_type": card_type,
		"display_name": display_name,
		"base_slot_count": base_slot_count,
		"base_reforges_per_slot": base_reforges_per_slot,
		"base_cost": base_cost,
		"accumulated_cost": accumulated_cost,
		"reforge_cost_mult": reforge_cost_mult,
		"expand_trigger_count": expand_trigger_count,
		"source": source,
		"replica_remaining": replica_remaining,
		"is_starter_grant": is_starter_grant,
		"state": state,
		"listed_price": listed_price,
		"shelf_index": shelf_index,
		"estimated_value": estimated_value,
		"rng_seed": rng_seed,
		"created_at_unix": created_at_unix,
		"slots": slots.duplicate(true),
		"roll_history": roll_history.duplicate(true),
		"pending_preview": pending_preview.duplicate(true)
	}


static func from_dict(data: Dictionary) -> CardInstance:
	var card := CardInstance.new()
	card.card_id = str(data.get("card_id", ""))
	card.card_type = str(data.get("card_type", "light_3"))
	card.display_name = str(data.get("display_name", "卡牌"))
	card.base_slot_count = int(data.get("base_slot_count", 3))
	card.base_reforges_per_slot = int(data.get("base_reforges_per_slot", 3))
	card.base_cost = int(data.get("base_cost", 0))
	card.accumulated_cost = int(data.get("accumulated_cost", 0))
	card.reforge_cost_mult = float(data.get("reforge_cost_mult", 1.0))
	card.expand_trigger_count = int(data.get("expand_trigger_count", 0))
	card.replica_remaining = maxi(0, int(data.get("replica_remaining", 0)))
	card.source = str(data.get("source", "original"))
	card.is_starter_grant = bool(data.get("is_starter_grant", false))
	card.state = str(data.get("state", STATE_IN_WAREHOUSE))
	card.listed_price = int(data.get("listed_price", 0))
	card.shelf_index = int(data.get("shelf_index", -1))
	card.estimated_value = int(data.get("estimated_value", 15))
	card.rng_seed = int(data.get("rng_seed", 0))
	card.created_at_unix = int(data.get("created_at_unix", 0))
	card.slots.clear()
	for raw_slot in data.get("slots", []):
		if typeof(raw_slot) == TYPE_DICTIONARY:
			card.slots.append({
				"affix_id": str(raw_slot.get("affix_id", "")),
				"remaining_reforges": int(raw_slot.get("remaining_reforges", card.base_reforges_per_slot)),
				"dangerous_used": int(raw_slot.get("dangerous_used", 0)),
				"is_extra": bool(raw_slot.get("is_extra", false))
			})
	card.roll_history.clear()
	for raw_entry in data.get("roll_history", []):
		if typeof(raw_entry) == TYPE_DICTIONARY:
			card.roll_history.append(raw_entry.duplicate(true))
	var raw_preview = data.get("pending_preview", {})
	card.pending_preview = raw_preview.duplicate(true) if typeof(raw_preview) == TYPE_DICTIONARY else {}
	return card
