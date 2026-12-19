extends SceneTree

func _init():
	var failure = run_tests()
	if failure.is_empty():
		print("TEMPER PASS")
		quit(0)
	else:
		printerr(failure)
		quit(1)

func run_tests():
	var db = preload("res://studio.gd").new()
	db.rng.seed = 1300
	if not db.tx("buy", 5):
		return "Could not buy the starting draft"
	var starting_state = db.s.duplicate(true)
	if db.rules.orders.size() != 5:
		return "Expected five temper categories"

	for category in db.rules.orders:
		db.s = starting_state.duplicate(true)
		db.rng.seed = 13000
		var preview_state = db.s.duplicate(true)
		var preview_rng = db.rng.state
		var weights = db.distribution(db.s.draft, category)
		if db.s != preview_state or db.rng.state != preview_rng:
			return "Preview for %s changed state or RNG" % category

		var total = 0.0
		var predicted = 0.0
		for affix_id in weights:
			var probability = weights[affix_id]
			if probability < 0.0 or not db.index.has(affix_id):
				return "Invalid preview entry for %s in %s" % [affix_id, category]
			total += probability
			if db.index[affix_id].category == category:
				predicted += probability
		if not is_equal_approx(total, 1.0):
			return "Preview probabilities for %s sum to %f" % [category, total]

		var hits = 0
		for j in range(1500):
			db.s = starting_state.duplicate(true)
			db.rng.seed = 13000 + j
			if not db.tx("temper", 0, category):
				return "Temper for %s failed on trial %d" % [category, j]
			var history = db.s.draft.get("history", [])
			if history.is_empty():
				return "Missing temper history for %s on trial %d" % [category, j]
			var new_id = history.back().get("new", "")
			if not db.index.has(new_id):
				return "Unknown new affix for %s on trial %d" % [category, j]
			if db.index[new_id].category == category:
				hits += 1
		var measured = hits / 1500.0
		print(category," predicted ",predicted," observed ",measured)
		if absf(measured - predicted) > 0.05:
			return "%s measured %.4f, predicted %.4f" % [category, measured, predicted]
		var repeat_failure = check_rejection(db, category, "Second temper for %s" % category)
		if not repeat_failure.is_empty():
			return repeat_failure

	var valid_category = db.rules.orders[0]
	db.s = starting_state.duplicate(true)
	var failure = check_rejection(db, "__invalid_category__", "Invalid category")
	if not failure.is_empty():
		return failure

	db.s = starting_state.duplicate(true)
	db.s.gold = db.rules.temper.extra - 1
	failure = check_rejection(db, valid_category, "Insufficient gold")
	if not failure.is_empty():
		return failure

	db.s = starting_state.duplicate(true)
	db.s.draft.used[0] = db.rules.safe
	return check_rejection(db, valid_category, "Slot at the safe limit")

func check_rejection(db, category, label):
	var state_before = db.s.duplicate(true)
	var rng_before = db.rng.state
	if db.tx("temper", 0, category):
		return "%s unexpectedly succeeded" % label
	if db.s != state_before or db.rng.state != rng_before:
		return "%s changed state or RNG" % label
	return ""