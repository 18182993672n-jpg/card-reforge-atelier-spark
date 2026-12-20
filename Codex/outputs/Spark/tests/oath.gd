extends SceneTree
const Pilot=preload("res://tests/pilot.gd")
const Studio=Pilot.Studio
const Trail=Pilot.Trail
var pilot=Pilot.new()
var failures=0
var checks=0
var path="user://oath-%d."%Time.get_ticks_usec()
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)
	return ok

func prepare(chapter):
	var db=pilot.prepare(chapter,[1708,1709,1705][chapter])
	var run=db.s.run
	run.step=3
	run.cleared=[0,1,2]
	run.seen=[0,1,2,3]
	run.entrance=""
	var a=Trail.new()
	a.boot(db)
	a.pos=a.atlas.CENTER
	a.advance(0.02,Vector2.ZERO)
	return a

func trial(chapter,follow):
	var a=prepare(chapter)
	var db=a.db
	db.file=path+str(chapter)+str(int(follow))+"."
	check(a.mode=="shrine" and a.cleared,"shrine")
	var before=db.s.duplicate(true)
	var save=db.file
	db.file="user://invalid-"+str(Time.get_ticks_usec())+"/error."
	check(not a.reward("vow") and db.s==before,"oath write rollback")
	db.file=save
	check(a.reward("vow") and db.s.run.oath==chapter and not a.reward("heal"),"exclusive shrine")
	var k=a.room.doors.find_key(4)
	a.pos=a.atlas.ENTRY[k]
	for t in 200:
		a.advance(0.02,a.atlas.DIR[k])
		if a.pending!="":break
	if not check(a.travel(k),"enter boss"):return
	db=Studio.new(save)
	a=Trail.new()
	a.boot(db)
	var cfg=db.rules.dungeon.pilgrimage.routes[chapter]
	check(a.lamps.size()==cfg.path.size() and a.lit==0,"restore oath at entry")
	var start=db.s.run.duplicate(true)
	var original=db.s.duplicate(true)
	var fake=start.duplicate(true)
	fake.flames=a.lamps.size()+1
	check(not db.tx("checkpoint",fake,"clear") and db.s==original,"reject inflated counter")
	for j in 1300:
		var axis=Vector2.ZERO
		if follow and a.lit<a.lamps.size():
			axis=a.pos.direction_to(a.lamps[a.lit])
			if a.charge<=0 and a.pos.distance_to(a.lamps[a.lit])>=68:a.request_dash(axis)
		elif follow:axis=pilot.drive(a,j)
		else:
			axis=a.pos.direction_to(Vector2(224,154)) if a.pos.distance_to(Vector2(224,154))>8 else Vector2.ZERO
			if chapter==0:
				axis=a.pos.direction_to(Vector2(275+80*cos(j*0.063),137+78*sin(j*0.063)))
				if j%61==0:a.request_dash(axis)
			if j%10==0:a.burst()
		a.advance(Pilot.STEP,axis)
		if a.cleared or a.dead or a.error!="":break
	print("OATH ",chapter+1," follow=",follow," lit=",a.lit," hp=",a.run.hp," time=",a.age," gold=",a.run.gold," dust=",a.run.dust," ",a.error)
	if not check(a.cleared and not a.dead,"finish boss"):return
	check((a.lit==a.lamps.size())==follow,"all lamps or forgo")
	check(a.run.gold==int(db.rules.dungeon.chapters[chapter].gold+db.rules.drops.kill+(cfg.gold if follow else 0)),"exact coins")
	check((a.run.get("earned",-1)==chapter)==follow and not a.run.has("oath") and not a.run.has("flames"),"atomic result")
	check(db.s.get("relays",{}).has(chapter)==follow,"unlock letter")
	check(not db.tx("checkpoint",a.run,"clear"),"no repeat")
	var loaded=Studio.new(save)
	check(loaded.s==db.s,"disk after battle")
	var totals=loaded.payout(loaded.s.run,a.ids,true)
	var old=loaded.s.gold
	check(loaded.tx("settle",a.run,"胜利") and loaded.s.gold==old+totals.gold and not loaded.tx("settle",a.run,"胜利"),"one payout")
	for n in 2:DirAccess.remove_absolute(ProjectSettings.globalize_path(save+str(n)))

func customers():
	var db=Studio.new(path)
	db.rng.seed=3412
	for i in 4:
		for j in 2:
			db.s.gold=240
			check(db.tx("buy",3) and db.tx("finish"),"purchase")
			var card=db.s.cards[0]
			check(db.tx("list",card.uid,0),"list")
			if i==0 and j==0:
				db.file="user://absent-%d/err."%Time.get_ticks_usec()
				var old=db.s.duplicate(true)
				check(not db.tx("browse",card.uid,0) and db.s==old,"failed sale keeps journal empty")
				db.file=path
			if not check(db.tx("browse",card.uid,i) and not db.get_card(card.uid),"sale"):return
			check(db.s.patrons[i].count==j+1 and db.s.patrons[i].uid==card.uid and not db.tx("browse",card.uid,i),"letters derive from actual sales")
	check(Studio.new(path).s.patrons==db.s.patrons,"load all customers")
	for n in 2:DirAccess.remove_absolute(ProjectSettings.globalize_path(path+str(n)))

func _init():
	for chapter in 3:
		trial(chapter,true)
		trial(chapter,false)
	customers()
	print("OATH=",checks," FAILED=",failures)
	quit(int(failures>0))
