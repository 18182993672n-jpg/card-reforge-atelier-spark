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
	await tap(1220,510)
	check(app.panel=="marks","open marks")
	await tap(1420,460)
	check(app.panel=="forge" and app.db.s.draft.get("goal","")=="sale","track rare")
	await tap(1220,510)
	await tap(793,268)
	check(app.db.imprint(app.db.s.draft)=="fan","inscribe")
	await tap(1260,720)
	check(app.panel=="guide","guide")
	await tap(905,386)
	check(app.target_type=="stat","select stat")
	var gold=app.db.s.gold
	await tap(1300,680)
	check(app.panel=="forge" and app.db.s.draft.get("tempered",false) and app.db.s.gold<=gold-13,"temper")
	await tap(1260,720)
	check(app.panel=="forge","no repeat")
	print("TOUCH MARKS=",count," FAILED=",bad)
	quit(int(bad>0))
