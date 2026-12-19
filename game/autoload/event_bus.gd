extends Node
## 全局跨模块最小事件总线 (Architecture Spec 3.1)

signal card_created(card_id: String, source: String)
signal card_updated(card_id: String)
signal card_listed(card_id: String, shelf_index: int, price: int)
signal card_delisted(card_id: String, shelf_index: int)
signal customer_arrived(customer_data: Dictionary)
signal customer_left(customer_id: String, bought: bool)
signal card_sold(card_id: String, customer_id: String, price: int)
signal expedition_started(card_id: String, map_seed: int)
signal expedition_ended(card_id: String, result: Dictionary)
signal economy_changed(gold: int, materials: int, reason: String)
signal shop_modifier_added(modifier: Dictionary)
signal draft_changed(card_data: Dictionary)
signal toast_requested(message: String, severity: String)


func emit_toast(message: String, severity: String = "info") -> void:
	toast_requested.emit(message, severity)
