extends SceneTree
const Studio=preload("res://studio.gd")
const Trail=preload("res://trail.gd")
var total=0
var failed=0
func check(ok,label):
	total+=1
	if not ok:
		printerr("FAIL ",label)
		failed+=1

func _init():
	var path="user://journey-%d."%Time.get_ticks_usec()
	var db=Studio.new(path)
	db.rng.seed=430
	db.tx("buy",8)
	db.s.draft.ids=["pos_stat_atk_100","pos_stat_lifesteal_100","pos_stat_aspd_200","pos_stat_dr_80","ignite","envenom","all_in","ice_ice_ice"]
	db.tx("finish")
	db.tx("equip",1)
	db.tx("start")
	var first_wallet=db.s.gold
	for chapter in 3:
		var route=[0,1,5,6,2,3,4] if chapter!=2 else [0,1,5,6,7,3,4]
		for i in route.size():
			var a=Trail.new()
			a.boot(db)
			check(a.chapter==chapter and a.run.step==route[i],"entry %d %d"%[chapter,i])
			check(not db.tx("descend",a.run),"no skip")
			if a.mode=="boss":check(a.mobs[0].kind==a.cfg.leaders[chapter],"boss")
			for j in 4000:
				a.advance(0.02,Vector2.RIGHT.rotated(j*0.05))
				if a.dead or a.cleared or a.error!="":break
				if j%20==0:a.burst()
			check(a.cleared and not a.dead,"clear "+str(route[i]))
			if not a.cleared:break
			if a.mode in ["shrine","cache"]:
				a.pos=a.atlas.CENTER
				check(a.reward(1 if a.mode=="cache" else "power"),"claim")
			if i+1<route.size():
				var k=a.room.doors.find_key(route[i+1])
				a.pos=a.atlas.ENTRY[k]
				for t in 260:
					a.advance(0.02,a.atlas.DIR[k])
					if a.pending!="":break
				check(a.pending==k and a.travel(k),"walk to next room")
		var q=db.s.run.duplicate(true)
		var gain=db.payout(q,db.s.cards[0].ids,true)
		check(gain.gold==q.gold+80 and gain.dust==q.dust,"forecast")
		check(db.payout(q,["fundraising"],false).dust==0,"loss modifier")
		check(4 in q.cleared and db.s.gold==first_wallet,"bank unchanged")
		check(not db.tx("checkpoint",q,"clear"),"one-time bonus")
		db=Studio.new(path)
		check(db.s.run==q,"load after boss")
		if chapter<2:
			db.file="user://no-dir-%d/bad"%Time.get_ticks_usec()
			check(not db.tx("descend",q) and db.s.run==q,"save rollback")
			db.file=path
			check(db.tx("descend",q),"advance act")
			check(not db.tx("descend",q) and not db.tx("settle",q,"胜利"),"stale checkpoint")
			db=Studio.new(path)
			var next=db.s.run
			check(next.seals.size()==chapter+1 and next.gold==q.gold and next.dust==q.dust and next.hp>=q.hp and next.claimed==[] and next.seen==[0],"carry and reset")
			var retreat=Studio.new()
			retreat.s=db.s.duplicate(true)
			check(retreat.tx("settle",next,"撤退") and retreat.s.gold==first_wallet+int(q.gold*0.5) and retreat.s.cards.is_empty(),"withdraw once")
		else:
			check(not db.tx("descend",q),"no fourth act")
			check(db.tx("settle",q,"胜利") and db.s.finals==1 and db.s.wins==1 and db.s.cards.is_empty() and db.s.gold==first_wallet+q.gold+80,"final settlement")
			check(not db.tx("settle",q,"胜利"),"no double payout")
		if failed:break
	for i in 2:
		if FileAccess.file_exists(path+str(i)):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+str(i)))
	for chapter in [1,2]:
		for safe in [false,true]:
			var sim=Studio.new()
			sim.tx("buy",3)
			sim.s.draft.ids=["","",""]
			sim.tx("finish")
			sim.tx("equip",1)
			sim.tx("start")
			sim.s.run.chapter=chapter
			sim.s.run.step=4
			var a=Trail.new()
			a.boot(sim)
			a.age=4
			a.delay=10
			a.stats.evasion=0
			a.mobs[0].hp*=0.45
			a.tick(0.01,Vector2.ZERO)
			check(a.trap and a.mobs.size()==3 and a.enraged,"phase 2 summons")
			if safe:a.pos=a.trap.safe if chapter==2 else Vector2(60,65)
			var hp=a.run.hp
			a.trap.time=0
			a.tick(0.01,Vector2.ZERO)
			check((a.run.hp==hp)==safe,"telegraph matches damage")
			a.mobs[0].hp=0
			a.tick(0.01,Vector2.ZERO)
			check(a.mobs.is_empty() and not a.trap and not a.shots,"boss cleanup")
	print("CAMPAIGN=",total," FAILED=",failed)
	quit(1 if failed else 0)
