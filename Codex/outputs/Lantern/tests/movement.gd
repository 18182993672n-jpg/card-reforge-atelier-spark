extends SceneTree
var count=0
var failed=0
func check(ok,what):
	count+=1
	if not ok:
		failed+=1
		printerr(what)
func _init():
	var rig=preload("res://art/company.gd").new()
	for k in "hero guest0 guest1 guest2 guest3 guest4 guest5 guest6 guest7 slime wolf shroom bud mage guard drake bat spider snake crab mole stag".split(" "):
		for v in 3:
			var parts=rig.load_rig(k+str(v))
			check(parts.any(func(p):return p[0]=="body" and p[2].get_surface_count()>0),k+str(v))
	var db=preload("res://studio.gd").new()
	db.rng.seed=91
	db.tx("buy",3)
	db.tx("finish")
	db.tx("equip",1)
	db.tx("start")
	var a=preload("res://trail.gd").new()
	a.boot(db)
	a.grace=2
	var old=a.pos
	a.tick(0.01,Vector2.UP)
	check(a.pos!=old and a.facing.y<0,"up")
	check(is_equal_approx(a.gait,old.distance_to(a.pos)*TAU/39.0),"distance")
	var cycle=a.gait
	for i in 9:a.tick(0.01,Vector2.ZERO)
	check(a.gait==cycle and a.pace==0,"idle")
	a.dash()
	for i in 10:a.tick(0.01,Vector2.ZERO)
	check(a.echoes.size()>0 and a.echoes.size()<=4,"dash")
	for i in 32:a.tick(0.01,Vector2.ZERO)
	check(a.echoes.is_empty(),"fade")
	var m={"p":a.pos+Vector2.DOWN*19,"kind":"slime","warn":0.02,"aim":a.pos,"total":20,"hp":20,"tick":0.0,"burn":0,"poison":0,"shock":0,"ice":0,"slow":0,"lock":0,"flash":0,"elite":false,"marked":false,"dmg":1,"speed":20}
	a.monster(m,0.01)
	check(m.rear and m.release==0,"windup")
	a.monster(m,0.02)
	check(m.release>0,"release")
	var clock=m.anim
	m.ice=1.0
	a.monster(m,0.02)
	check(clock==m.anim,"freeze")
	print("MOVEMENT=",count," FAILED=",failed)
	quit(int(failed>0))
