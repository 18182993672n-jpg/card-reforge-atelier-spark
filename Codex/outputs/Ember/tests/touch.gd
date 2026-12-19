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
	app.db.rng.seed=108
	app.db.s.muted=true
	app.change_music()
	await process_frame
	await tap(348,550)
	check(app.page=="shop","title")
	await tap(235,252)
	check(app.panel=="forge","workbench")
	await tap(1114,685)
	check(app.db.s.draft.get("base")==8,"buy")
	await tap(532,692)
	check(app.focus==7,"eighth slot")
	await tap(1120,615)
	check(app.db.s.draft.used[7]==1,"roll")
	await tap(1305,105)
	check(app.confirm=="draft","draft exit")
	await tap(890,510)
	check(not app.panel,"save draft")
	await tap(230,247)
	await tap(1120,697)
	check(app.panel=="bag","finish")
	await tap(1093,706)
	check(app.db.group("worn").size()==1,"equip")
	await tap(1142,701)
	check(app.page=="fight","fight")
	await tap(720,727)
	check(app.trail.run.step==1,"challenge")
	var e=InputEventScreenTouch.new()
	e.index=0
	e.position=Vector2(177,628)
	e.pressed=true
	app._input(e)
	var d=InputEventScreenDrag.new()
	d.index=0
	d.position=Vector2(242,628)
	app._input(d)
	check(app.stick.x>0.9,"drag")
	e.index=1
	e.position=Vector2(1280,640)
	app._input(e)
	check(app.trail.charge>0 and app.stick.x>0.9,"multitouch")
	e.index=0
	e.pressed=false
	app._input(e)
	check(app.stick==Vector2.ZERO,"release")
	await tap(1357,50)
	check(app.panel=="pause","pause")
	await tap(219,670)
	await tap(894,516)
	check(app.panel=="end" and not app.db.s.run,"retreat")
	await tap(694,670)
	check(app.page=="shop" and app.db.s.cards.is_empty(),"return")
	await tap(1040,754)
	check(app.panel=="book","book")
	await tap(552,698)
	check(app.bookpos==7,"book paging")
	print("TOUCH=",count," FAILED=",bad)
	app.free()
	await create_timer(0.25).timeout
	quit(1 if bad else 0)
