extends SceneTree
var checks=0
var failed=0
func check(ok,why):
	checks+=1
	if not ok:
		printerr("FAIL ",why)
		failed+=1

func _init():
	var guide=preload("res://art/mentor.gd").new()
	var db=preload("res://studio.gd").new()
	var suggested=0
	var rescued=0
	for size in [3,5,8]:
		for i in 80:
			db.s.gold=int(db.rules.capital)
			db.s.draft={}
			db.s.cards=[]
			db.rng.seed=1000+i
			check(db.tx("buy",size),"buy")
			var d=db.s.draft
			var key=["fan","ward","dash","sale"][i%4]
			db.tx("track",key)
			var before=db.s.duplicate(true)
			var stream=db.rng.state
			var advice=guide.lesson(db,0)
			if advice[2]=="slot":
				var index=advice[3]
				var p=db.mark_chance(d,index,key)
				check(d.used[index]<db.rules.safe and p>0 and db.fee(index)<=db.s.gold,"safe and affordable")
				for j in d.ids.size():
					if db.free_slot(d,j) or db.fee(j)<=db.s.gold:check(p+1e-6>=db.mark_chance(d,j,key),"safe best chance")
				suggested+=1
			check(db.s==before and db.rng.state==stream,"hint side effect free")
			db.s.gold=0
			var poor=guide.lesson(db,0)
			check(poor[2]!="slot" or db.free_slot(d,poor[3]),"never advise spending unavailable gold")
			db.s.gold=int(db.rules.capital)
			db.tx("finish")
			var item=db.s.cards.front()
			var n=db.reachable_price(item,4)
			check(n<0 or db.quote(item,n).chance>0,"suggested price is saleable")
			check(n==4 or db.quote(item,n+1).chance<=0,"highest viable price")
			if n>=0 and n<4:rescued+=1
	check(suggested>0 and rescued>0,"cover both hint paths")
	print("LESSONS=",checks," slots=",suggested," prices=",rescued," FAILED=",failed)
	quit(int(failed>0))
