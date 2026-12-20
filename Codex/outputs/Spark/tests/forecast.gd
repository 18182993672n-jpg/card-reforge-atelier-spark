extends SceneTree
const Studio=preload("res://studio.gd")

func _init():
	var db=Studio.new()
	db.rng.seed=1701
	db.tx("buy",8)
	var old=db.s.duplicate(true)
	var stream=db.rng.state
	var d=db.s.draft
	var failed=0
	var checks=0
	for mark in db.rules.inscriptions:
		var start=Time.get_ticks_usec()
		for guide in ["","effect","stat"]:
			var results=[]
			for slot in d.ids.size():
				results.append(db.mark_chance(d,slot,mark,guide))
			for slot in d.ids.size():
				var cached=db.mark_chance(d,slot,mark,guide)
				db.forecasts.clear()
				if cached!=results[slot] or cached!=db.mark_chance(d,slot,mark,guide):failed+=1
				checks+=1
			if mark=="fan":print("fan ",guide," ",results)
		print(mark," grid cross-check us ",Time.get_ticks_usec()-start)
	if old!=db.s or stream!=db.rng.state:failed+=1
	var p=db.mark_chance(d,4,"fan")
	d.used[4]=int(db.rules.safe)
	if not is_equal_approx(db.mark_chance(d,4,"fan"),p*(1-db.risk(d.used[4]))):failed+=1
	print("FORECAST=",checks+2," FAILED=",failed)
	quit(int(failed>0))
