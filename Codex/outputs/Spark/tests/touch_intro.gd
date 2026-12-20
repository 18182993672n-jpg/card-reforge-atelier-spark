extends SceneTree

var app
var count=0
var failures=0

func _init():
	call_deferred("run")

func check(ok,msg):
	count+=1
	if not ok:
		printerr("FAIL ",msg)
		failures+=1

func tap(x,y):
	await RenderingServer.frame_post_draw
	for down in [true,false]:
		var event=InputEventScreenTouch.new()
		event.pressed=down
		event.position=Vector2(x,y)
		app._input(event)
	await process_frame

func shot(name):
	if "shots" not in OS.get_cmdline_user_args():return
	await RenderingServer.frame_post_draw
	var path=ProjectSettings.globalize_path("res://../../work/v14/")
	DirAccess.make_dir_recursive_absolute(path)
	root.get_texture().get_image().save_png(path+name+".png")

func run():
	app=preload("res://main.gd").new()
	var db=preload("res://studio.gd").new()
	app.db=db
	root.add_child(app)
	app.wait=100
	db.rng.seed=1701
	await tap(348,550)
	await shot("welcome")
	var wallet=db.s.gold
	await tap(1177,730)
	check(app.panel=="forge" and db.s.gold==wallet,"open from hint for free")
	await shot("purchase")
	await tap(1754,39)
	await tap(1291,731)
	check(not app.mentor.active(db) and db.s.gold==wallet,"skip")
	await tap(1693,45)
	await tap(948,685)
	check(app.panel=="options","options")
	await tap(1198,225)
	await tap(995,333)
	await tap(993,445)
	await tap(1378,545)
	check(app.mentor.active(db) and db.s.motion==0 and db.s.bgm==0 and db.s.sfx==2 and app.music.stream_paused,"settings")
	await shot("options")
	await tap(1260,680)
	await tap(1300,680)
	await tap(563,137)
	await tap(1252,672)
	await tap(1280,666)
	await tap(1384,697)
	check(db.s.draft.get("goal")=="fan","first tracked blank")
	var before=db.s.duplicate(true)
	await tap(1644,754)
	check(app.confirm=="unmarked" and db.s==before,"catch missed activation")
	await shot("prevent")
	await tap(702,507)
	check(app.panel=="marks" and not app.confirm and db.s==before,"decide")
	await tap(793,268)
	await tap(169,572)
	await shot("essential")
	await tap(857,39)
	check(app.panel=="marks" and db.imprint(db.s.draft)=="fan","inspect essential")
	await tap(1480,102)
	await tap(1644,754)
	check(app.panel=="bag" and db.can_deliver(db.s.cards[0]),"ready to deliver")
	await tap(795,98)
	await tap(1340,675)
	await tap(1070,510)
	await tap(1342,675)
	check(db.s.sold==1 and not app.panel,"first card handover")
	await shot("again")
	await tap(1177,730)
	await tap(414,699)
	check(db.s.draft.get("base")==3 and db.s.next==3,"start another")
	app.free()
	await create_timer(0.25).timeout
	print("TOUCH INTRO=",count," FAILED=",failures)
	quit(int(failures>0))
