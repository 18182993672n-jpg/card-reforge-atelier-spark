extends Node
## S01 经济系统：唯一金币/材料账本与原子流水 (Autoload: EconomyManager)

const MAX_LEDGER_ENTRIES := 200

var gold: int = 160
var materials: int = 0
var ledger: Array[Dictionary] = []
var pending_battle_penalties: Array[Dictionary] = []


func _ready() -> void:
	reset_to_defaults()


func reset_to_defaults() -> void:
	var defaults := GameData.get_economy_defaults()
	gold = int(defaults.get("starting_gold", 160))
	materials = int(defaults.get("starting_materials", 0))
	ledger.clear()
	pending_battle_penalties.clear()
	EventBus.economy_changed.emit(gold, materials, "init")


func can_afford_gold(amount: int) -> bool:
	return amount >= 0 and gold >= amount


func can_afford_materials(amount: int) -> bool:
	return amount >= 0 and materials >= amount


func spend_gold(amount: int, reason: String, ref_id: String = "", notify: bool = true) -> bool:
	if amount < 0 or gold < amount:
		return false
	if amount == 0:
		return true
	gold -= amount
	_record_tx("gold", -amount, reason, ref_id)
	if notify:
		EventBus.economy_changed.emit(gold, materials, reason)
	return true


func add_gold(amount: int, reason: String, ref_id: String = "") -> bool:
	if amount < 0:
		return false
	if amount == 0:
		return true
	gold += amount
	_record_tx("gold", amount, reason, ref_id)
	EventBus.economy_changed.emit(gold, materials, reason)
	return true


func spend_materials(amount: int, reason: String, ref_id: String = "", notify: bool = true) -> bool:
	if amount < 0 or materials < amount:
		return false
	if amount == 0:
		return true
	materials -= amount
	_record_tx("materials", -amount, reason, ref_id)
	if notify:
		EventBus.economy_changed.emit(gold, materials, reason)
	return true


func add_materials(amount: int, reason: String, ref_id: String = "") -> bool:
	if amount < 0:
		return false
	if amount == 0:
		return true
	materials += amount
	_record_tx("materials", amount, reason, ref_id)
	EventBus.economy_changed.emit(gold, materials, reason)
	return true


func add_pending_battle_penalty(penalty: Dictionary) -> void:
	pending_battle_penalties.append(penalty.duplicate(true))


func consume_pending_battle_penalties() -> Array[Dictionary]:
	var active: Array[Dictionary] = []
	var remaining: Array[Dictionary] = []
	for p in pending_battle_penalties:
		var left: int = int(p.get("remaining_battles", 1))
		if left > 0:
			active.append(p.duplicate(true))
			if left - 1 > 0:
				var updated := p.duplicate(true)
				updated["remaining_battles"] = left - 1
				remaining.append(updated)
	pending_battle_penalties = remaining
	return active


func _record_tx(currency: String, delta: int, reason: String, ref_id: String) -> void:
	ledger.append({
		"timestamp": int(Time.get_unix_time_from_system()),
		"currency": currency,
		"delta": delta,
		"balance_gold": gold,
		"balance_materials": materials,
		"reason": reason,
		"ref_id": ref_id
	})
	if ledger.size() > MAX_LEDGER_ENTRIES:
		ledger.pop_front()


func serialize() -> Dictionary:
	return {
		"gold": gold,
		"materials": materials,
		"ledger": ledger.duplicate(true),
		"pending_battle_penalties": pending_battle_penalties.duplicate(true)
	}


func deserialize(data: Dictionary) -> void:
	gold = int(data.get("gold", 160))
	materials = int(data.get("materials", 0))
	ledger.clear()
	for entry in data.get("ledger", []):
		if typeof(entry) == TYPE_DICTIONARY:
			ledger.append(entry.duplicate(true))
	pending_battle_penalties.clear()
	for p in data.get("pending_battle_penalties", []):
		if typeof(p) == TYPE_DICTIONARY:
			pending_battle_penalties.append(p.duplicate(true))
	EventBus.economy_changed.emit(gold, materials, "load")
