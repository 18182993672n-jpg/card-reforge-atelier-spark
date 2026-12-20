extends SceneTree

const Pilot=preload("res://tests/pilot.gd")
var failed=0
var checks=0

func check(ok,name):
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",name)

func arena(id):
	var db=Pilot.new().prepare(0,1708)
	db.s.cards[0].ids=[id,"",""]
	var a=Pilot.Trail.new()
	a.boot(db)
	a.stats.evasion=0
	a.mobs[0].cd=99
	a.delay=99
	a.mobs[0].speed=0
	a.pulse_next=99
	return a

func _init():
	for hz in [20,24,30,45,60,90,120]:
		var a=arena("boiling_frog")
		var shield=a.ward
		check(a.risk_note().contains("温水煮青蛙"),"before first drain")
		for i in hz*7:a.tick(1.0/hz,Vector2.ZERO)
		check(is_equal_approx(a.run.hp,a.stats.max_hp*0.75) and not a.risk_note(),"five ticks only at "+str(hz))
		check(a.last_loss=="boiling_frog" and a.ward==shield and not a.absorbed_total,"direct loss")
		var b=arena("perpetual_motion")
		for i in ceili(hz*1.2):b.tick(1.0/hz,Vector2.ZERO)
		check(b.risk_note().contains("永动机") and is_equal_approx(b.run.hp,b.stats.max_hp*0.98),"stopped")
		var h=b.run.hp
		b.age=1.98
		b.dash(Vector2.RIGHT)
		for i in ceili(hz*0.12):b.tick(1.0/hz,Vector2.ZERO)
		check(not b.risk_note() and b.walking and b.run.hp==h,"dashing is movement")
	var a=arena("boiling_frog")
	a.mode="fight"
	a.cleared=true
	a.mobs.clear()
	a.run.hp=a.stats.max_hp*0.25
	check(a.risk_note().contains("撤退"),"next fight warning")
	a.run.hp+=0.25
	check(a.risk_note()=="","above threshold")
	a.run.hp=0.5
	check(a.trial_result().hp==1,"fractional hp")
	for kind in a.db.rules.injuries:
		var b=arena("boiling_frog")
		b.hurt(1,null,false,kind)
		check(b.last_loss=="" and b.absorbed_total==1,"shielded")
		b.inv=0
		b.hurt(500,null,false,kind)
		check(b.last_loss==kind and b.trial_result().hp==0,"source label "+kind)
	print("DRAIN=",checks," FAILED=",failed)
	quit(int(failed>0))
