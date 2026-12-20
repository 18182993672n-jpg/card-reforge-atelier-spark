extends SceneTree
# Local showcase. Use --write-movie with --fixed-fps 30. Only the inputs
# and the seed are scripted. All cards, projectiles and payouts use game logic.
var app

func _init():
	call_deferred("play")

func hold(seconds):
	for i in roundi(30*seconds):await process_frame

func practice():
	app.command("practice")
	for i in 900:
		if app.panel=="report":break
		if not app.practice:return false
		app.stick=Vector2.RIGHT.rotated(i*0.047*50.0/30.0)
		if i%10==0 and i>=20:app.command("burst")
		if i in [35,129]:app.command("dash")
		await process_frame
	print("REPORT ",app.last_trial)
	return app.panel=="report"

func play():
	app=preload("res://main.gd").new()
	app.db=preload("res://studio.gd").new()
	app.db.rng.seed=1701
	root.add_child(app)
	app.set_process_input(false)
	app.wait=60
	await hold(1.65)
	app.command("enter")
	await hold(2.0)
	app.command("lantern")
	await hold(3.0)
	app.command("accept","fan")
	await hold(0.9)
	app.command("follow","fan")
	await hold(1.6)
	app.command("buy",8)
	await hold(1.6)
	app.command("slot",4)
	await hold(1.2)
	app.command("guide")
	await hold(2.3)
	app.command("close")
	for mark in ["ward","fan"]:
		app.command("marks")
		await hold(1.5)
		app.command("inscribe",mark)
		await hold(1.4)
		if not await practice():
			printerr("FAIL trial interrupted")
			quit(1)
			return
		await hold(2.75)
		app.command("return_card")
		await hold(0.9)
	app.command("finish")
	await hold(1.6)
	app.command("lantern")
	await hold(1.7)
	app.command("offer",app.selected)
	await hold(1.2)
	app.command("agree")
	await hold(2.4)
	app.command("home")
	await hold(1.7)
	print("DELIVERED ",app.db.s.get("lights",[]))
	var sold=app.db.s.sold
	app.free()
	await hold(0.25)
	quit(int(sold!=1))
