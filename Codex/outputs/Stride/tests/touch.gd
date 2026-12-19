extends SceneTree
# Run in the graphical renderer. Feed screen events in the logical viewport.
var app
var count=0
var bad=0

func _init():
	call_deferred("run")

func check(cond,description):
	count+=1
	if not cond:
		printerr("FAIL ",description)
		bad+=1

func tap(x,y):
	await RenderingServer.frame_post_draw
	for down in [true,false]:
		var e=InputEventScreenTouch.new()
		e.position=Vector2(x,y)
		e.pressed=down
		app._input(e)
	await process_frame

func run():
	app=preload("res://main.gd").new()
	root.add_child(app)
	app.db=preload("res://studio.gd").new()
	app.db.rng.seed=1701
	app.db.s.muted=true
	app.change_music()
	await process_frame
	await tap(348,550)
	check(app.page=="shop","title")
	await tap(934,48)
	check(app.panel=="guild","workshop")
	await tap(1480,102)
	await tap(133,150)
	check(app.panel=="gate","blue gate")
	await tap(1480,102)
	await tap(463,423)
	check(app.panel=="bag","display table")
	await tap(1481,103)
	await tap(140,407)
	check(app.panel=="forge","workbench")
	await tap(1384,697)
	check(app.db.s.draft.get("base")==8,"buy")
	await tap(542,705)
	check(app.focus==7,"eighth slot")
	var snapshot=app.db.s.duplicate(true)
	var stream=app.db.rng.state
	await tap(175,43)
	check(app.practice and app.trail.db!=app.db,"isolated trial")
	app.trail.pos=Vector2(224,218)
	app.trail.mobs[0].p=Vector2(244,218)
	await tap(1650,426)
	check(app.trail.cooldown>0,"touch volley")
	for m in app.trail.mobs:m.hp=0
	app.trail.age=2
	await process_frame
	await process_frame
	check(app.panel=="report","trial results")
	await tap(1070,515)
	check(app.panel=="forge" and app.focus==7 and app.db.s==snapshot and stream==app.db.rng.state,"trial preserved draft and rng")
	var previous=app.db.s.draft.ids[7]
	await tap(1080,720)
	check(app.db.s.draft.ids[7]!=previous,"overwritten")
	check(app.db.s.draft.used[7]==1,"roll")
	app.db.s.draft.used[7]=3
	var wallet=app.db.s.gold
	await tap(1080,720)
	check(app.confirm=="risk" and app.db.s.gold==wallet,"hazard prompt")
	await tap(700,510)
	check(app.confirm=="" and app.db.s.gold==wallet,"cancel free")
	app.db.rules.risk[0]=0.0
	var fee=app.db.fee(7)
	await tap(1080,720)
	await tap(1070,510)
	check(app.db.s.gold==wallet-fee and app.db.s.draft.used[7]==4,"confirm charge once")
	await tap(1761,44)
	check(app.confirm=="draft","draft exit")
	await tap(1070,510)
	check(not app.panel,"save draft")
	await tap(162,400)
	await tap(1644,754)
	check(app.panel=="bag","finish")
	await tap(1273,706)
	check(app.db.group("worn").size()==1,"equip")
	await tap(1322,701)
	check(app.page=="fight","fight")
	await tap(1555,85)
	check(app.map_open,"open map")
	await tap(900,640)
	check(not app.map_open,"close map")
	var k=app.trail.room.doors.keys()[0]
	app.trail.pos=app.trail.atlas.ENTRY[k]
	await process_frame
	for j in 240:
		app.trail.advance(0.02,app.trail.atlas.DIR[k])
		if app.trail.pending!="":break
	await process_frame
	await process_frame
	check(app.trail.run.step==1,"challenge")
	var e=InputEventScreenTouch.new()
	e.index=0
	e.position=Vector2(357,628)
	e.pressed=true
	app._input(e)
	var d=InputEventScreenDrag.new()
	d.index=0
	d.position=Vector2(422,628)
	app._input(d)
	check(app.stick.x>0.9,"drag")
	e.index=1
	e.position=Vector2(1630,658)
	app._input(e)
	check(app.trail.charge>0 and app.stick.x>0.9,"multitouch")
	e.index=0
	e.pressed=false
	app._input(e)
	check(app.stick==Vector2.ZERO,"release")
	app.preview_room(6)
	app.trail.pos=app.trail.atlas.CENTER
	await process_frame
	await process_frame
	await tap(900,728)
	check(app.panel=="altar","altar")
	await tap(900,340)
	check(app.trail.ward_max==20 and 6 in app.db.s.run.claimed,"shield claim")
	app.preview_room(4)
	app.trail.age=2
	app.trail.mobs[0].hp=0
	await process_frame
	await process_frame
	check(app.trail.cleared and app.trail.chapter==0,"boss exits")
	await tap(1120,574)
	check(app.trail.chapter==1 and app.trail.run.step==0 and app.trail.ward_max==20,"continue with seals")
	await tap(1732,51)
	check(app.panel=="pause","pause")
	await tap(399,670)
	await tap(1074,516)
	check(app.panel=="end" and not app.db.s.run,"retreat")
	await tap(874,670)
	check(app.page=="shop" and app.db.s.cards.is_empty(),"return")
	await tap(1546,45)
	check(app.panel=="book","book")
	await tap(732,698)
	check(app.bookpos==7,"book paging")
	print("TOUCH=",count," FAILED=",bad)
	app.free()
	await create_timer(0.25).timeout
	quit(1 if bad else 0)
