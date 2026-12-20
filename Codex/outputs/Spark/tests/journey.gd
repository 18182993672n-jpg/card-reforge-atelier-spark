extends SceneTree

# No teleportation or edits to the player's stats, equipment, loot or map.
# Revisit two branches on purpose, including an occasional dead-end in act I.
const ROUTES=[
	[0,1,7,8,7,1,5,6,2,3,4],
	[0,1,5,6,2,3,4],
	[0,1,2,1,5,6,7,3,4]
]
const Pilot=preload("res://tests/pilot.gd")
const Studio=Pilot.Studio
const Game=preload("res://main.gd")
const DT=Pilot.STEP
var pilot=Pilot.new()
var app
var db
var prefix="user://journey-%s-%s."%[OS.get_process_id(),Time.get_ticks_usec()]
var failed=0
var checks=0
var frames=0
var hit_counts={}
var scan="sample" in OS.get_cmdline_user_args()
var shots=OS.get_environment("SPARK_JOURNEY")
var record=not shots.is_empty()
var run_tag=""
var replays=0
var peak_size=0

func _init():
	call_deferred("test")

func check(ok,msg):
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",run_tag," ",msg," ",db.error)
	return ok

func snapshot(tag):
	if not record:return
	app.queue_redraw()
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	check(image.save_png(shots.path_join(run_tag+"-"+tag+".png"))==OK,"screenshot "+tag)

func disk():
	if not db.file:return
	peak_size=maxi(peak_size,FileAccess.get_file_as_bytes(db.file+str(db.s.rev%2)).size())
	var loaded=Studio.new(db.file)
	check(loaded.s==db.s and loaded.rng.state==db.rng.state,"disk and rng at rev "+str(db.s.rev))

func resume_run():
	if not db.file:return
	disk()
	db=Studio.new(db.file)
	app.db=db
	app.command("enter")
	check(app.trail.run==db.s.run or db.s.run.hp<0,"restore room progress")

func drive(v):
	frames+=1
	app.stick=v
	app._process(DT)

func walk(target):
	var a=app.trail
	while a.dash_time>0:drive(Vector2.ZERO)
	if a.pos.distance_to(target)<4:return true
	var grid=AStarGrid2D.new()
	grid.region=Rect2i(0,0,113,69)
	grid.cell_size=Vector2(4,4)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var start=Vector2i((a.pos/4).round())
	var goal=Vector2i((target/4).round())
	for box in a.boxes:
		var first=Vector2i((box.grow(9).position/4).floor())
		var last=Vector2i((box.grow(9).end/4).ceil())
		grid.fill_solid_region(Rect2i(first,last-first+Vector2i.ONE))
	for p in [start,goal]:
		for y in range(p.y-3,p.y+4):
			for x in range(p.x-3,p.x+4):
				var id=Vector2i(x,y)
				if grid.is_in_boundsv(id):grid.set_point_solid(id,not a.atlas.accessible(a.room,Vector2(id)*4,7,false))
	if grid.is_point_solid(start):
		var best=INF
		for y in range(start.y-2,start.y+3):
			for x in range(start.x-2,start.x+3):
				var id=Vector2i(x,y)
				var tile=Vector2(id)*4
				var dist=a.pos.distance_to(tile)
				if not grid.is_point_solid(id) and dist<best and a.atlas.clear_line(a.room,a.pos,tile,6.99):
					best=dist
					start=id
	grid.set_point_solid(goal,false)
	var points=grid.get_point_path(start,goal)
	if not check(not points.is_empty(),"missing path in "+a.room.title+" "+str(a.pos)):return false
	points.append(target)
	for point in points:
		for j in 10:
			if a.pos.distance_to(point)<2.7:break
			drive(((point-a.pos)/(maxf(145,a.stats.move_speed)*DT)).limit_length(1.0))
		if not check(a.pos.distance_to(point)<3,"stuck in "+a.room.title+" "+str(a.pos)+" toward "+str(point)):return false
	return true

func traverse(next):
	var a=app.trail
	var k=a.room.doors.find_key(next)
	if not check(k!=null,"missing link"):return false
	if not walk(a.atlas.ENTRY[k]):return false
	for j in 150:
		drive(a.atlas.DIR[k])
		if a!=app.trail or a.error:break
	return check(a!=app.trail and app.trail.run.step==next and not a.error,"cross doorway "+a.room.title)

func combat(a,j):
	if a.mode=="boss":return pilot.drive(a,j)
	# Circle the outside of the pillars. Stop and seek a line of sight if
	# the last mob is still hidden after one lap.
	var target=Vector2(224+187*cos(j*0.036),136+88*sin(j*0.036))
	if j>520 and not a.aim():
		target=a.atlas.waypoint(a.room,a.pos,a.mobs[0].p)
	var v=a.pos.direction_to(target)
	if j%12==0:app.command("burst")
	if a.charge<=0 and j>26:
		for m in a.mobs:
			if m.p.distance_to(a.pos)<32 and m.warn>0:a.request_dash(v)
		for b in a.shots:
			if b.has("v") and b.p.distance_to(a.pos)<25:a.request_dash(v)
	return v

func buy(size):
	app.command("forge")
	app.command("buy",size)
	if not check(db.s.draft and db.s.draft.base==size,"normal purchase"):return false
	disk()
	for key in ["fan","ward","dash"]:
		if not db.ingredients(db.s.draft,key).has(-1):
			app.command("marks")
			app.command("inscribe",key)
			break
	app.command("finish")
	if app.confirm:app.command("agree")
	return check(app.panel=="bag" and db.get_card(app.selected),"sealed")

func replay_all(finished):
	disk()
	db=Studio.new(db.file)
	app.db=db
	var progress=db.s.duplicate(true)
	var rng=db.rng.state
	var files=[FileAccess.get_file_as_bytes(db.file+"0"),FileAccess.get_file_as_bytes(db.file+"1")]
	app.command("history")
	if not check(app.panel=="history" and db.s.get("reports",[]).size()==1,"open report from end"):return
	var report=db.s.reports[0]
	check(report.battles.size()==14 if finished else not report.battles.back().stats.won,"battle count and outcome")
	await snapshot("history")
	var totals={}
	for field in hit_counts:totals[field]=0
	for i in report.battles.size():
		app.command("choose_room",i)
		var row=report.battles[i]
		for field in totals:totals[field]+=row.stats[field]
		check(not row.run.has("battles") and app.battle_index==i,"one non-recursive checkpoint")
		if row.run.step==4:await snapshot("boss"+str(row.run.chapter))
		app.command("rehearse")
		var a=app.trail
		if not check(a.rehearsing and a.db!=db and not a.db.file and a.run==row.run and a.pos==row.pos,"rebuild starting state"):return
		for j in 3600:
			drive(combat(a,j))
			if a.mode=="boss" and j==58:await snapshot("arena"+str(a.chapter))
			if a.dead or a.cleared or app.panel:break
		if not check(app.panel=="report","practice finished"):return
		for key in ["normal","echo","fan","dashes","perfect","parries","absorbed","hp","won","time","loss","lit"]:
			check(row.stats[key]==app.rehearsal[key],"rehearsal mismatch %s %s %s vs %s"%[row.title,key,row.stats[key],app.rehearsal[key]])
		replays+=1
		if i==report.battles.size()-1:
			await snapshot("compare")
			app.command("rehearse")
			check(not app.panel and app.trail.age==0,"restart")
		app.command("return_card")
		check(app.panel=="history" and not app.practice and app.page=="shop","return to correct panel")
	check(totals==hit_counts,"every hit and dodge counted once")
	print("REPLAY ",run_tag," battles=",report.battles.size()," outcome=",report.result," last_loss=",report.battles.back().stats.loss," stats=",totals)
	app.command("close")
	check(app.panel=="log","back to ledger")
	app.command("close")
	check(db.s==progress and db.rng.state==rng and files==[FileAccess.get_file_as_bytes(db.file+"0"),FileAccess.get_file_as_bytes(db.file+"1")],"unchanged saves and random stream")

func expedition(size):
	if not buy(size):return
	var card=db.get_card(app.selected)
	var origin=db.s.gold
	var dust=db.s.dust
	app.command("equip")
	app.command("start")
	if not check(db.s.run and db.s.run.step==0 and card.state=="away","departure"):return
	var world=db.s.run.seed
	var finished=false
	hit_counts={"normal":0,"fan":0,"echo":0,"dashes":0,"perfect":0,"absorbed":0}
	frames=0
	for chapter in 3:
		var route=ROUTES[chapter]
		for i in route.size():
			var a=app.trail
			if not check(a.run.step==route[i] and a.chapter==chapter and a.run.seed==world,"arrive"):return
			if record and run_tag=="3-1708" and chapter==2 and a.mode=="boss":
				var entrance=Studio.new()
				entrance.file=shots.path_join("entrance.")
				entrance.s=db.s.duplicate(true)
				check(entrance.save_state(),"movie checkpoint")
			var already=a.cleared
			var before=a.run.duplicate(true)
			for j in 3600:
				if a.cleared or a.dead or a.error:break
				drive(combat(a,j) if a.mobs else Vector2.ZERO)
				if record and run_tag=="3-10026" and j==39 and a.run.step==1 and chapter==0:await snapshot("drain")
			if not check((a.cleared or a.dead) and not a.error,"combat "+a.room.title+" at "+str(a.pos)):return
			if already:check(before==a.run,"no income on revisits")
			var stats=a.trial_result()
			for field in hit_counts:hit_counts[field]+=stats[field]
			if not scan:print(run_tag," ",chapter+1,"/",a.run.step," ",a.room.title," hp=",snappedf(a.run.hp,0.1)," sec=",snappedf(a.age,0.1)," loot=",a.run.gold,"+",a.run.dust," revisit=",already)
			if a.dead:break
			if a.mode in ["shrine","cache"]:
				if not walk(a.atlas.CENTER):return
				if a.mode=="cache":
					app.command("altar")
					app.command("seal",[0,1,2,0][a.run.get("seals",[]).size()])
				else:
					app.command("reward","heal" if a.run.hp<a.stats.max_hp*0.6 else "power")
				if not check(a.run.step in a.run.claimed and not a.reward("heal"),"claim once"):return
			if not check(db.s.gold==origin and db.s.dust==dust,"deferred payout"):return
			disk()
			if i+1<route.size() and not traverse(route[i+1]):return
		if app.trail.dead:break
		if not check(db.s.run.seen.size()==app.trail.atlas.rooms.size() and db.s.run.cleared.size()==db.s.run.seen.size(),"all rooms cleared"):return
		await snapshot("act"+str(chapter+1))
		resume_run()
		if chapter<2:
			app.command("descend")
			resume_run()
		else:
			app.command("settle","胜利")
			finished=true
	var q=app.trail.run
	var payout=db.payout(q,card.ids,finished)
	if not check(app.panel=="end" and not db.s.run and not db.get_card(card.uid) and not db.tx("settle",q,"胜利" if finished else "失败"),"one payout"):return
	check(db.s.gold==origin+payout.gold and db.s.dust==dust+payout.dust,"bank balance")
	check(db.s.get("finals",0)==int(finished) and (not finished or app.summary[4]==24 and q.seals.size()==4),"finals and loot")
	disk()
	await snapshot("return")
	if record and run_tag=="3-1708":
		for k in 2:
			var source=ProjectSettings.globalize_path(db.file+str(k))
			check(DirAccess.copy_absolute(source,shots.path_join("synthetic."+str(k)))==OK,"sandbox device save")
	var net=payout.gold-card.cost
	print("JOURNEY ",run_tag," map=",world," clear=",int(finished)," rooms=",app.summary[4]," stop=",q.chapter+1,"/",q.step," time=",snappedf(frames*DT,0.01)," net=",net," dust=",payout.dust," kills=",app.summary[5]," counts=",hit_counts," ids=",card.ids)
	if scan:app.command("home")
	else:
		check(finished==(not run_tag.ends_with("-10026")),"fixture outcome")
		await replay_all(finished)
	if db.s.gold<db.rules.blanks["3"]:app.command("aid")
	check(app.page=="shop" and buy(3) and app.selected==card.uid+1,"next card after return")
	disk()

func test():
	for size in [3,5,8]:
		for i in (range(10000,10030) if scan else [1708,10026]):
			run_tag="%d-%d"%[size,i]
			db=Studio.new("" if scan else prefix+run_tag+".")
			db.rng.seed=i
			app=Game.new()
			app.db=db
			root.add_child(app)
			app.set_process(false)
			app.set_process_input(false)
			app.command("enter")
			if record:app.command("mute")
			await expedition(size)
			app.free()
			if db.file:
				for j in 2:
					var path=db.file+str(j)
					if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
			if failed:break
		if failed:break
	if DisplayServer.get_name()!="headless":await create_timer(0.28).timeout
	print("JOURNEYS checks=",checks," replays=",replays," largest_slot_bytes=",peak_size," FAILED=",failed)
	quit(int(failed>0))
