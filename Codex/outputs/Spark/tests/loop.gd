extends SceneTree
# One disk save, normal purchases, three destinations. Skip walking to the
# centre of shrines and doorways, then use the real collision and travel path.
const Studio=preload("res://studio.gd")
const Trail=preload("res://trail.gd")
var path="user://loop-%d."%Time.get_ticks_usec()
var db
var checks=0
var errors=0

func check(ok,msg):
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL ",msg)
	return ok

func reopen():
	var loaded=Studio.new(path)
	check(loaded.s==db.s and loaded.rng.state==db.rng.state,"disk and rng")
	db=loaded

func ledger(label):
	var gold=int(db.rules.capital)
	var dust=0
	for row in db.s.logs:
		gold+=row[2]
		dust+=row[3]
	check(gold==db.s.gold and dust==db.s.dust and db.s.cards.is_empty() and not db.s.run and not db.s.draft,"wallet and items after "+label)
	print(label," gold=",gold," dust=",dust," sales=",db.s.sales," active=",db.lantern_goal())

func play():
	db=Studio.new(path)
	db.rng.seed=32
	check(db.tx("accept","fan") and db.tx("buy",3),"start ordinary")
	reopen()
	check(db.tx("finish") and db.tx("list",1,0),"stock")
	reopen()
	check(db.tx("browse",1,0) and db.s.sold==1 and not db.tx("browse",1,0),"ordinary sale once")
	reopen()
	ledger("shop")
	db.rng.seed=1701
	if not check(db.tx("buy",8) and db.tx("inscribe","fan") and db.tx("finish") and db.tx("equip",2) and db.tx("start"),"equip first eligible card"):return
	for i in 5:
		reopen()
		var a=Trail.new()
		a.boot(db)
		check(a.run.step==i,"arrival")
		for step in 4000:
			if step%20==0:a.burst()
			a.advance(0.02,Vector2.RIGHT.rotated(0.05*step))
			if a.dead or a.cleared or a.error!="":break
		if not check(a.cleared and not a.dead,"room "+str(i)):return
		if a.mode=="shrine":
			a.pos=a.atlas.CENTER
			check(a.reward("heal"),"shrine")
		if i==4:break
		var k=a.room.doors.find_key(i+1)
		a.pos=a.atlas.ENTRY[k]
		for step in 260:
			a.advance(0.02,a.atlas.DIR[k])
			if a.pending!="":break
		if not check(a.pending==k and a.travel(k),"walk corridor"):return
	reopen()
	var result=db.s.run.duplicate(true)
	check(db.tx("settle",result,"胜利") and not db.tx("settle",result,"胜利"),"settlement once")
	reopen()
	check(db.lantern_goal()=="fan" and not db.tx("deliver",2,"fan"),"consumed card unavailable")
	ledger("expedition")
	db.rng.seed=1701
	check(db.tx("buy",8) and db.tx("inscribe","fan") and db.tx("finish"),"replacement")
	reopen()
	check(db.tx("deliver",3,"fan") and not db.tx("deliver",3,"fan"),"delivery once")
	reopen()
	ledger("lantern")
	check(db.s.wins==1 and db.s.sold==2 and db.s.lights[0].uid==3 and db.tx("buy",3),"fourth cycle unlocked")

func _init():
	play()
	for n in 2:DirAccess.remove_absolute(ProjectSettings.globalize_path(path+str(n)))
	print("LOOP=",checks," FAILED=",errors)
	quit(int(errors>0))
