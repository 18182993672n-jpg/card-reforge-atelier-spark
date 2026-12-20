extends SceneTree

const Pilot=preload("res://tests/pilot.gd")
const Studio=Pilot.Studio
var app
var db
var pilot=Pilot.new()
var prefix="user://history-%s-%s."%[OS.get_process_id(),Time.get_ticks_usec()]
var checks=0
var failed=0
var shots=OS.get_environment("SPARK_JOURNEY")
var film="movie" in OS.get_cmdline_user_args()

func _init():
	call_deferred("test")

func check(ok,what):
	checks+=1
	if not ok:
		printerr("FAIL ",what)
		failed+=1
	return ok

func tap(x,y):
	await RenderingServer.frame_post_draw
	for down in [true,false]:
		var event=InputEventScreenTouch.new()
		event.pressed=down
		event.position=Vector2(x,y)
		app._input(event)
	await process_frame

func show(tag="",length=0):
	for i in (length if film else 1):
		app.t+=Pilot.STEP
		app.queue_redraw()
		await RenderingServer.frame_post_draw
	if tag and shots:
		check(root.get_texture().get_image().save_png(shots.path_join(tag+".png"))==OK,"shot")

func duel():
	var a=app.trail
	for i in 1500:
		app.stick=pilot.drive(a,i)
		app._process(Pilot.STEP)
		if film:await RenderingServer.frame_post_draw
		if a.cleared or a.dead or app.panel:break
	return a

func test():
	# Isolate the UI on a single boss-room fixture. journey.gd separately
	# drives from the store through all corridors with unmodified purchases.
	if film:
		db=Studio.new(shots.path_join("entrance."))
		if not check(db.s.run and db.s.run.step==4 and db.s.run.chapter==2,"missing movie checkpoint"):
			quit(1)
			return
		print("Story checkpoint rooms=",db.s.run.visited+db.s.run.seen.size()," cleared combats=",db.s.run.battles.size()," seed=",db.s.run.seed)
	else:db=pilot.prepare(2,1705)
	db.file=prefix
	if film and db.s.muted:db.tx("mute")
	app=preload("res://main.gd").new()
	app.db=db
	root.add_child(app)
	app.set_process(false)
	app.set_process_input(false)
	app.touch_ui=true
	app.command("enter")
	var a=await duel()
	if not check(a.cleared,"first clear"):
		quit(1)
		return
	await show("first-clear",46)
	if not film:
		var balance=db.s.duplicate(true)
		db.file="user://missing-%d/bad."%Time.get_ticks_usec()
		app.command("settle","胜利")
		check(not app.panel and db.s==balance and db.error,"write failure restores card and excludes record")
		db.file=prefix
		app.ttl=0
	await tap(877,562)
	if not check(app.panel=="end" and db.s.reports.size()==1,"retry once"):
		quit(1)
		return
	app.command("settle","胜利")
	check(db.s.reports.size()==1 and db.s.wins==1,"no duplicate")
	await show("receipt",73)
	await tap(1230,681)
	if not check(app.panel=="history","receipt to history"):
		quit(1)
		return
	await show("book",72)
	if not film:
		await tap(1484,102)
		check(app.panel=="log","to ledger")
		await tap(643,105)
		check(app.panel=="history","from ledger")
		# Keep a real unfinished draft and previous trial while rehearsing.
		check(db.tx("buy",5),"new draft")
		app.last_trial={"uid":db.s.draft.uid,"hp":17}
		app.previous_trial={"uid":db.s.draft.uid,"hp":18}
	var old=db.s.duplicate(true)
	var stream=db.rng.state
	await tap(1301,688)
	if not check(app.page=="fight" and app.practice and app.trail.rehearsing and app.trail.db!=db,"rehearsal"):
		quit(1)
		return
	var b=await duel()
	check(app.panel=="report" and b.cleared and a.hits==b.hits and a.run.hp==b.run.hp,"same input, same result")
	print("REHEARSAL original=",a.trial_result()," attempt=",b.trial_result())
	await show("rehearsal",96)
	await tap(686,584)
	check(not app.panel and app.trail.age==0 and app.trail.rehearsing,"rehearse again")
	await tap(1613,60)
	check(app.panel=="history" and not app.practice,"abort")
	await show("",36)
	if not film:
		await tap(1290,686)
		app.set_process_input(true)
		app._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		app.set_process_input(false)
		check(app.panel=="history" and not app.practice and app.stick==Vector2.ZERO,"focus loss cancels rehearsal")
		check(app.last_trial.hp==17 and app.previous_trial.hp==18,"draft records preserved")
	check(db.s==old and db.rng.state==stream and Studio.new(prefix).s==old,"disk, stream, cards untouched")
	if not film:await more()
	app.free()
	for i in 2:
		if FileAccess.file_exists(prefix+str(i)):DirAccess.remove_absolute(ProjectSettings.globalize_path(prefix+str(i)))
	await create_timer(0.25).timeout
	print("HISTORY TOUCH=",checks," FAILED=",failed)
	quit(int(failed>0))

func more():
	# Verify both letters remain accessible after a repeat sale.
	app.command("home")
	for i in 2:
		if not db.s.draft:db.tx("buy",3)
		var id=db.s.draft.uid
		check(db.tx("finish") and db.tx("list",id,0) and db.tx("browse",id,0) and not db.get_card(id),"sale")
	app.command("log")
	await tap(835,101)
	check(app.panel=="journal" and db.s.patrons[0].count==2,"repeat customer")
	await show("second-letter")
	await tap(1360,622)
	check(app.first_letter,"read first")
	await show("first-letter")
	await tap(1360,622)
	check(not app.first_letter,"read followup")
	for i in 6:
		# Separate short fixtures to check retention and retreat states.
		app.command("home")
		check(db.tx("buy",3) and db.tx("finish"),"make")
		var id=db.s.cards[0].uid
		check(db.tx("equip",id) and db.tx("start"),"equip")
		app.room()
		var start=app.trail
		for j in 30:
			if start.pos.distance_to(start.atlas.CENTER)<5:break
			app.stick=start.pos.direction_to(start.atlas.CENTER)
			app._process(Pilot.STEP)
		app.stick=start.atlas.DIR[start.room.doors.keys()[0]]
		for j in 150:
			app._process(Pilot.STEP)
			if app.trail!=start:break
		check(app.trail!=start and app.trail.run.step==1,"first doorway")
		app.stick=Vector2.ZERO
		for j in 30:app._process(Pilot.STEP)
		app.command("pause")
		app.command("ask","retreat")
		app.command("agree")
		check(app.panel=="end" and db.s.reports[0].battles[0].stats.retired,"retreat")
	check(db.s.reports.size()==int(db.rules.journal_limit) and db.s.reports.back().card.uid==4,"oldest evicted only")
	check(Studio.new(prefix).s==db.s,"archive survives reload")
	await tap(1250,685)
	await tap(354,681)
	check(app.report_index==5 and app.battle_index==0,"select oldest")
	await show("six")
	await tap(1313,685)
	check(app.trail.run.uid==4 and app.trail.rehearsing,"right old card")
	app.command("close")
	app.command("home")
	check(db.tx("buy",3) and db.tx("finish") and db.tx("equip",db.s.cards[0].uid) and db.tx("start"),"failure setup")
	app.room()
	var starting=app.trail
	app.stick=Vector2.UP
	for j in 9:app._process(Pilot.STEP)
	app.stick=starting.atlas.DIR[starting.room.doors.keys()[0]]
	for j in 150:
		app._process(Pilot.STEP)
		if app.trail!=starting:break
	if not check(app.trail!=starting,"enter first fight"):return
	app._process(Pilot.STEP)
	var before=db.s.duplicate(true)
	db.file="user://missing-%d/error."%Time.get_ticks_usec()
	app.trail.dead=true
	app._process(Pilot.STEP)
	check(app.panel=="retry" and db.s==before,"failed death write held")
	db.file=prefix
	app.command("close")
	for j in 8:app._process(Pilot.STEP)
	check(app.panel=="retry" and db.s==before and Studio.new(prefix).s==before,"no per-frame retry")
	await show("retry")
	await tap(905,578)
	check(app.panel=="end" and db.s.reports[0].result=="失败" and db.s.reports[0].card.uid==before.run.uid,"one failure after retry")
	var rev=db.s.rev
	app.command("retry_settle")
	check(db.s.rev==rev and db.s==Studio.new(prefix).s,"no duplicate on double tap")
