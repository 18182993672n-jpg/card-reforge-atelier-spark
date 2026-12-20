extends SceneTree
# Observer-only entry point. No player saves, import or changes to the release build.
class Visit extends "res://main.gd":
	var started=-1
	var times={}
	var buys=0

	func note(key):
		if started<0 or times.has(key):return
		times[key]=Time.get_ticks_msec()-started
		print("%6.1f s   %s" % [times[key]/1000.0,key])

	func command(cmd,a:Variant=0):
		if cmd=="enter" and started<0:
			started=Time.get_ticks_msec()
			note("进店")
		super.command(cmd,a)
		if cmd=="slot" and panel=="forge" and db.s.draft:note("选槽")
		if cmd=="guide" and panel=="guide":note("打开引导")
		if cmd=="practice" and practice:note("试打")

	func transact(op,a=0,b=0):
		var ok=super.transact(op,a,b)
		if not ok:return false
		match op:
			"buy":
				buys+=1
				note("购买卡胚")
				if buys==2:note("购买第二张卡胚")
				if times.has("封卡"):note("封卡后再买卡胚")
			"accept":note("接委托")
			"temper":note("引导重铸")
			"roll":note("普通重铸")
			"inscribe":
				if a!="":note("启用刻印")
			"finish":note("封卡")
			"deliver":note("交付")
			"list":note("上架")
			"start":note("出征")
		return true

func _init():
	call_deferred("begin")

func begin():
	var app=Visit.new()
	app.db=preload("res://studio.gd").new()
	root.add_child(app)
	print("空档试玩，关窗不保留进度。自首次进店起在本机控制台显示操作用时。")
	if "check" not in OS.get_cmdline_user_args():return
	app.wait=100
	app.db.rng.seed=1701
	app.command("enter")
	app.command("forge")
	app.command("buy",8)
	app.command("slot",1)
	app.command("guide")
	app.command("close")
	app.command("finish","empty")
	app.command("forge")
	app.command("buy",3)
	await process_frame
	var ok=app.db.file=="" and app.db.s.next==3 and app.db.s.cards.size()==1 and app.times.size()==7
	for key in ["进店","购买卡胚","选槽","打开引导","封卡","购买第二张卡胚","封卡后再买卡胚"]:
		ok=ok and app.times.has(key)
	app.free()
	await create_timer(0.2).timeout
	print("ISOLATION=",ok)
	quit(int(not ok))
