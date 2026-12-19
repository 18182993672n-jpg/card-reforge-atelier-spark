extends SceneTree

func _init():
	var db = preload("res://studio.gd").new()
	var pristine = db.s.duplicate(true)
	var list_rate = db.rules.visitors.rates.find(1.0)
	if list_rate < 0:
		push_error("Visitor rates must include 1.0.")
		quit(1)
		return

	var total_failed = 0
	for base in [3, 5, 8]:
		var order_index = 0
		for order_type in db.rules.orders:
			var initial_matches = 0
			var rerolled = 0
			var gained_match = 0
			var split=[0,0.0,0,0.0]
			var total_net_change = 0.0
			var net_improved = 0
			var failed_tx = 0

			for j in range(500):
				db.s = pristine.duplicate(true)
				db.s.sold = order_index
				db.rng.seed = 12345 + j

				if not _tx_succeeded(db.tx("buy", base)):
					failed_tx += 1
					continue

				var d = db.s.draft
				if db.matches_order(d):
					initial_matches += 1
					continue

				var slot = -1
				for i in range(d.ids.size()):
					var id = d.ids[i]
					if id.is_empty():
						continue
					if slot < 0:
						slot = i
					if db.index[id].polarity == "negative":
						slot = i
						break

				if slot < 0:
					continue

				var pos=0 if db.index[d.ids[slot]].polarity=="negative" else 2
				var before_net = db.quote(d, list_rate).net
				if not _tx_succeeded(db.tx("roll", slot)):
					failed_tx += 1
					continue

				rerolled += 1
				var after = db.s.draft
				if db.matches_order(after):
					gained_match += 1

				var net_change = db.quote(after, list_rate).net - before_net
				total_net_change += net_change
				split[pos]+=1
				split[pos+1]+=net_change
				if net_change > 0:
					net_improved += 1

			var mean_net_change = 0.0
			if rerolled > 0:
				mean_net_change = total_net_change / float(rerolled)

			print("%d,%s,%d,%d,%d,%.6f,%d,%d,%d,%.0f,%d,%.0f" % [
				base,
				_csv_field(str(order_type)),
				initial_matches,
				rerolled,
				gained_match,
				mean_net_change,
				net_improved,
				failed_tx,split[0],split[1],split[2],split[3],
			])
			total_failed += failed_tx
			order_index += 1

	quit(1 if total_failed > 0 else 0)

func _tx_succeeded(result):
	if result is Dictionary:
		result = result.get("ok", false)
	return result is bool and result

func _csv_field(value):
	if "," in value or "\"" in value or "\n" in value or "\r" in value:
		return "\"" + value.replace("\"", "\"\"") + "\""
	return value