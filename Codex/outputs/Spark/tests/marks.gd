extends SceneTree
var checks=0
var failed=0
func check(ok,msg):
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",msg)
func _init():
	var path="user://marks-%d."%Time.get_ticks_usec()
	var studio=preload("res://studio.gd")
	var db=studio.new(path)
	db.rng.seed=1701
	db.tx("buy",8)
	var d=db.s.draft
	var initial=db.s.duplicate(true)
	check(not db.tx("inscribe","sale"),"reject unavailable")
	check(db.tx("track","sale"),"track")
	check(studio.new(path).s.draft.goal=="sale","persist")
	check(db.mark_chance(db.s.draft,2,"sale")==0,"two missing")
	db.file=""
	for key in db.rules.inscriptions:
		db.s=initial.duplicate(true)
		d=db.s.draft
		if key=="sale":
			for tag in ["meta","fun"]:
				for id in db.index:
					if db.index[id].active and db.index[id].category==tag:
						d.ids[0 if tag=="meta" else 1]=id
						break
		var price=db.value(d)
		var gold=db.s.gold
		var stream=db.rng.state
		check(db.tx("inscribe",key) and db.imprint(d)==key,key)
		check(db.s.gold==gold and db.rng.state==stream,"no cost")
		check(db.value(d)==price+int(db.bonus(d,"sale")),"sale")
		check(db.tx("finish") and not db.tx("inscribe",""),"freeze")
		db.s.dust=20
		check(db.tx("plate",1) and db.tx("copy",1),"plate")
		check(db.imprint(db.get_card(2))==key,"replica")
		check(db.tx("equip",2) and db.tx("start"),"start")
		var a=preload("res://trail.gd").new()
		a.boot(db)
		check(a.fan_size==db.volley_size(d.ids)+(2 if key=="fan" else 0),"fan")
		check(a.ward_max==a.cfg.ward+(6 if key=="ward" else 0),"ward")
		check(is_equal_approx(a.dash_cd,a.cfg.dash*(0.75 if key=="dash" else 1.0)),"dash")
	db.s=initial.duplicate(true)
	var before=db.s.duplicate(true)
	for key in db.rules.inscriptions:
		var slot=4 if key=="fan" else 3
		var prob=db.mark_chance(before.draft,slot,key,"effect")
		var success=0
		for n in 1000:
			db.s=before.duplicate(true)
			db.rng.seed=n+1
			db.tx("inscribe",key)
			db.tx("temper",slot,"effect")
			if not db.ingredients(db.s.draft,key).has(-1):success+=1
			elif db.s.draft.get("imprint","")!="":failed+=1
		print(key," predicted ",prob," measured ",success/1000.0)
		check(absf(prob-success/1000.0)<0.05,"forecast")
	for size in [3,5,8]:
		var counts=[0,0,0,0]
		var any_ready=0
		var blank=studio.new().s
		for n in 1000:
			db.s=blank.duplicate(true)
			db.rng.seed=10000+n
			db.tx("buy",size)
			var j=0
			var ready=false
			for key in db.rules.inscriptions:
				if not db.ingredients(db.s.draft,key).has(-1):
					counts[j]+=1
					ready=true
				j+=1
			if ready:any_ready+=1
		print(size," slots /1000 ",counts," any ",any_ready)
	print("MARKS=",checks," FAILED=",failed)
	for i in 2:DirAccess.remove_absolute(ProjectSettings.globalize_path(path+str(i)))
	quit(int(failed>0))
