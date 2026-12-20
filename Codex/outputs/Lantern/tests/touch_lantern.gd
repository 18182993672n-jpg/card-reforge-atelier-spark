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
	var path=ProjectSettings.globalize_path("res://../../work/v13/")
	DirAccess.make_dir_recursive_absolute(path)
	root.get_texture().get_image().save_png(path+name+".png")

func run():
	app=preload("res://main.gd").new()
	app.db=preload("res://studio.gd").new()
	root.add_child(app)
	app.db.s.muted=true
	app.change_music()
	app.wait=60
	await process_frame
	await tap(348,550)
	await shot("shop")
	await tap(563,137)
	check(app.panel=="lantern","letter at shelf")
	for i in 3:
		var key=["fan","ward","dash"][i]
		await shot("letter"+str(i+1))
		await tap(1252,672)
		check(app.db.lantern_goal()==key,"accept "+key)
		await tap(1280,666)
		check(app.panel=="forge","follow "+key)
		app.db.rng.seed=1701
		await tap(1384,697)
		check(app.db.s.draft.get("goal")==key,"tracked "+key)
		if i==0:await shot("forge")
		await tap(1220,510)
		await tap(793+(628 if key=="dash" else 0),268+(203 if key=="ward" else 0))
		check(app.db.imprint(app.db.s.draft)==key,"mark "+key)
		if i==0:
			await tap(169,572)
			await shot("risk")
			await tap(1260,720)
			await shot("guide")
			await tap(1480,102)
		await tap(1644,754)
		check(app.panel=="bag","seal")
		await tap(795,98)
		check(app.panel=="lantern" and not app.receipt,"offer")
		if i==0:await shot("offer")
		var before=app.db.s.duplicate(true)
		await tap(1340,675)
		check(app.confirm=="offer","confirm")
		await tap(700,510)
		check(app.db.s==before and app.confirm=="","cancel")
		await tap(1340,675)
		await tap(1070,510)
		check(app.receipt and app.db.s.sold==i+1 and app.db.s.cards.is_empty(),"receipt")
		await shot("receipt"+str(i+1))
		if i<2:await tap(872,673)
	await tap(1342,675)
	check(app.page=="shop" and not app.panel and app.db.s.lights.size()==3,"shop lit")
	await shot("lit")
	await tap(555,139)
	check(app.panel=="lantern" and not app.db.lantern_order(),"completed")
	await tap(1480,102)
	check(app.panel=="","close")
	print("TOUCH LANTERN=",count," FAILED=",failures)
	app.free()
	await create_timer(0.15).timeout
	quit(int(failures>0))
