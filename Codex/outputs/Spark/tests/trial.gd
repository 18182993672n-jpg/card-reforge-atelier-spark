extends SceneTree

var errors=0
var checks=0
var app

func check(ok,msg):
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL ",msg)

func _init():
	call_deferred("run")

func shot(name):
	if "shots" not in OS.get_cmdline_user_args():return
	app.queue_redraw()
	await RenderingServer.frame_post_draw
	var folder=ProjectSettings.globalize_path("res://../../work/v14/")
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder+name+".png")

func run():
	app=preload("res://main.gd").new()
	app.db=preload("res://studio.gd").new()
	root.add_child(app)
	app.set_process(false)
	app.db.s.muted=true
	app.change_music()
	app.db.rng.seed=1701
	app.command("enter")
	app.command("forge")
	app.command("buy",8)
	for mark in ["ward","fan"]:
		check(app.db.tx("inscribe",mark),"activate "+mark)
		var old=app.db.s.duplicate(true)
		var stream=app.db.rng.state
		app.command("practice")
		var a=app.trail
		check(a.trial and a.db!=app.db and a.mark==mark,"trial")
		for i in 1800:
			if a.age>0.7:a.burst()
			if i==58 or i==215:a.dash()
			a.advance(0.02,Vector2.RIGHT.rotated(0.047*i))
			if i==53 and mark=="fan":await shot("practice")
			if a.dead or a.cleared:break
		app._process(0)
		check(app.panel=="report" and app.last_trial.mark==mark,"finished")
		check(app.last_trial.normal+app.last_trial.fan==a.hits and a.fan_hits>0,"direct hits attributed")
		check(app.previous_trial.is_empty() if mark=="ward" else app.previous_trial.mark=="ward","only same card")
		print(mark," ",app.last_trial)
		if mark=="fan":await shot("trial")
		app.command("return_card")
		check(app.db.s==old and app.db.rng.state==stream,"trial leaves crafting and rng untouched")
	app.command("finish")
	app.command("forge")
	app.command("buy",5)
	app.command("practice")
	var a=app.trail
	a.stats.evasion=0
	a.stats.damage_taken=1
	a.stats.damage_reduction=0
	a.ids=[]
	a.ward=7
	a.hurt(10)
	a.hurt(10)
	check(a.absorbed_total==7,"only actual absorption, no invulnerable damage")
	a.dash()
	a.dash()
	check(a.dashes==1,"only accepted dash")
	a.impact(a.mobs[0],1,true)
	check(a.echo_hits==1 and a.hits==0 and a.fan_hits==0,"echo separate")
	a.dead=true
	app._process(0)
	check(not app.previous_trial and not app.last_trial.won,"failure on different card has no comparison")
	var completed=app.last_trial.duplicate(true)
	app.command("practice")
	app.command("return_card")
	check(app.last_trial==completed,"abort never replaces completed trial")
	app.free()
	if DisplayServer.get_name()!="headless":await create_timer(0.25).timeout
	print("TRIAL=",checks," FAILED=",errors)
	quit(int(errors>0))
