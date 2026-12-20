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
	var pilot=preload("res://tests/pilot.gd").new()
	app=preload("res://main.gd").new()
	var db=pilot.prepare(0,1708)
	db.s.run.step=3
	db.s.run.cleared=[0,1,2]
	db.s.run.seen=[0,1,2,3]
	app.db=db
	db.s.muted=true
	root.add_child(app)
	app.wait=90
	app.set_process(false)
	await tap(348,550)
	var a=app.trail
	a.pos=a.atlas.CENTER
	app._process(0.02)
	await shot("shrine")
	await tap(1270,730)
	check(app.panel=="vow","choose vow")
	await shot("pact")
	await tap(527,670)
	check(not app.panel and not db.s.run.has("oath") and 3 not in db.s.run.claimed,"preview free")
	await tap(1270,730)
	await tap(1180,670)
	check(not app.panel and db.s.run.oath==0 and 3 in db.s.run.claimed,"take vow")
	var k=a.room.doors.find_key(4)
	a.pos=a.atlas.ENTRY[k]
	for j in 240:
		app.stick=a.atlas.DIR[k]
		app._process(0.02)
		if app.trail!=a:break
	a=app.trail
	check(a.mode=="boss" and a.lamps.size()==2,"load boss")
	for j in 900:
		if a.lit<a.lamps.size():
			app.stick=a.pos.direction_to(a.lamps[a.lit])
			if a.charge<=0 and a.pos.distance_to(a.lamps[a.lit])>=68:app.command("dash")
		else:app.stick=pilot.drive(a,j)
		app._process(pilot.STEP)
		if j==20:await shot("lamp")
		if a.cleared or a.dead or a.error!="":break
	check(a.cleared and a.run.earned==0 and a.lit==2 and db.s.relays.has(0),"clear with lights")
	await shot("reward")
	await tap(605,581)
	check(app.panel=="end","settlement")
	await tap(874,670)
	check(app.page=="shop" and not db.s.run,"shop")
	db.rng.seed=88
	db.tx("buy",3)
	db.tx("finish")
	var id=db.s.cards[0].uid
	db.tx("list",id,0)
	db.tx("browse",id,0)
	await tap(1266,539)
	await tap(827,98)
	check(app.panel=="journal" and app.letter_index==0 and db.s.patrons[0].count==1,"customer letter")
	await shot("mail")
	await tap(423,523)
	check(app.letter_index==4,"oath letter")
	await shot("diary")
	await tap(1480,102)
	check(app.panel=="log","back to log")
	await tap(1480,102)
	app.command("forge")
	db.rng.seed=1701
	app.command("buy",8)
	app.command("finish")
	var card=db.get_card(app.selected)
	card.frozen_value=250
	app.price=4
	var gold=db.s.gold
	var before=db.rng.state
	await tap(1164,628)
	check(app.panel=="bag" and app.price==3 and db.s.gold==gold and db.rng.state==before and card.state=="bag","adjust over-budget without listing")
	await tap(1164,628)
	check(card.state=="listed" and card.price==375,"list separately")
	app.free()
	await create_timer(0.25).timeout
	print("TOUCH OATH=",count," FAILED=",failures)
	quit(int(failures>0))
