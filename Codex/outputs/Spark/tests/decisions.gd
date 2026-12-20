extends SceneTree
# Compare one normal paid reroll of a starting slot, before drawing any
# expansion slots. The metric is eligibility, not activation, sales or retention.
func _init():
	var db=preload("res://studio.gd").new()
	var initial=db.s.duplicate(true)
	var mark=db.rules.lanterns[0].mark
	var failed=0
	for size in [3,5,8]:
		var groups=[0,0]
		var first=[0.0,0.0]
		var best=[0.0,0.0]
		var changed=[0,0]
		for i in 1000:
			db.s=initial.duplicate(true)
			db.rng.seed=10000+i
			if not db.tx("buy",size):
				failed+=1
				continue
			var d=db.s.draft
			var stream=db.rng.state
			var group=int(not db.ingredients(d,mark).has(-1))
			var choices=[]
			for slot in mini(d.get("original_slots",d.base),d.ids.size()):
				if not db.free_slot(d,slot) and db.fee(slot)<=db.s.gold:
					choices.append(db.mark_chance(d,slot,mark))
			if not choices:continue
			groups[group]+=1
			first[group]+=choices[0]
			best[group]+=choices.max()
			if choices.max()-choices[0]>0.0001:changed[group]+=1
			if db.rng.state!=stream or choices.max()>1 or choices.min()<0:failed+=1
		for group in 2:
			var n=groups[group]
			if not n:
				failed+=1
				continue
			print("%d slots ready=%d n=%d first=%.2f%% best=%.2f%% better=%d"%[size,group,n,first[group]*100/n,best[group]*100/n,changed[group]])
	print("DECISIONS FAILED=",failed)
	quit(int(failed>0))
