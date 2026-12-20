extends SceneTree
func _init():
	var db=preload("res://studio.gd").new()
	db.rng.seed=9201
	db.tx("buy",5)
	var d=db.s.draft
	var a=db.pool.positiveeffect
	d.ids=[a[0],a[1],db.pool.positivestat[0],"",""]
	var bad=0
	for k in 4:
		d.used[0]=int(db.rules.safe) if k==2 else 0
		if k==1:d.ids[1]=""
		if k==3:d.ids[0]=""
		var original=db.s.duplicate(true)
		var stream=db.rng.state
		var info=db.order_advice(d,0)
		if db.s!=original or stream!=db.rng.state or info.sole!=(k in [1,2]):bad+=1
		var success=0
		for j in 4000:
			db.s=original.duplicate(true)
			if not db.tx("roll",0,1):bad+=1
			elif db.s.draft and db.matches_order(db.s.draft):success+=1
		print(k," predicted ",info.prob," observed ",success/4000.0)
		if abs(info.prob-success/4000.0)>0.03:bad+=1
		db.s=original
		d=db.s.draft
	print("ADVICE FAILED=",bad)
	quit(int(bad>0))
