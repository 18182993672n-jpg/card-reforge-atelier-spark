extends SceneTree

const Pilot=preload("res://tests/pilot.gd")
const SEEDS=[1708,1709,1705]
var pilot=Pilot.new()
var app
var errors=0
var frames=0
var inspect_bullets="scan" in OS.get_cmdline_user_args()
var missed=0
var observed=0
var crowded=0
var output=OS.get_environment("SPARK_CAPTURE")
var moving="movie" in OS.get_cmdline_user_args()

func _init():
	call_deferred("play")

func frame(label=""):
	app.queue_redraw()
	if moving or inspect_bullets or label!="":
		await RenderingServer.frame_post_draw
		if label!="" and output!="":
			if root.get_texture().get_image().save_png(output.path_join(label+".png"))!=OK:errors+=1
	frames+=1

# Check the actual viewport, including damage numbers and HUD, at the same
# coordinate used by collision. Count each visible projectile on each frame.
func inspect(a,chapter,j):
	if a.shots.is_empty():return
	var image=root.get_texture().get_image()
	var scale=Vector2(image.get_size())/Vector2(1800,810)
	var view=Rect2i(Vector2i.ZERO,image.get_size())
	for b in a.shots:
		if b.has("target"):continue
		var p=Vector2i((app.world_origin()+b.p*app.ZOOM)*scale)
		if not view.has_point(p):continue
		observed+=1
		var clear=false
		for y in range(p.y-2,p.y+3):
			for x in range(p.x-2,p.x+3):
				if not view.has_point(Vector2i(x,y)):continue
				var color=image.get_pixel(x,y)
				if color.r>0.95 and color.g>0.90 and color.b>0.69:clear=true
		if not clear:
			# Two simultaneous bullets may share a silhouette until they split.
			if a.shots.any(func(v):return not is_same(b,v) and v.has("v") and v.p.distance_to(b.p)<6.5):
				crowded+=1
			else:
				if missed<6:print("HIDDEN ",chapter+1," frame=",j," at=",p," color=",image.get_pixelv(p))
				missed+=1

func play():
	for i in 3:
		var db=pilot.prepare(i,SEEDS[i])
		app=preload("res://main.gd").new()
		app.db=db
		app.db.s.muted=not moving
		root.add_child(app)
		app.set_process(false)
		app.set_process_input(false)
		app.command("enter")
		var a=app.trail
		var events={}
		var j=0
		for k in (19 if moving else 1):await frame()
		var start=frames
		var tape=[]
		while j<900 and not a.cleared and not a.dead and a.error=="" and not app.panel:
			var input=pilot.drive(a,j)
			app.stick=input
			tape.append([input.x,input.y,a.dashes,a.volley])
			app._process(Pilot.STEP)
			var name=""
			var warn=(a.trap or a.pulse!=null)
			var progress=(a.trap.time/a.trap.full if a.trap else (a.pulse.left/a.cfg.pulse_delay if a.pulse!=null else 1.0))
			if j==23:name="enter"
			elif warn and progress<0.55 and not "tell" in events:name="tell"
			elif a.blooms and a.warning().kind=="rose" and a.warning().danger and not "bloom" in events:name="bloom"
			elif a.enraged and a.mobs.size()>1 and not "guards" in events:name="guards"
			elif a.perfects and not "dodge" in events:name="dodge"
			elif a.ward_flash>0 and not "ward" in events:name="ward"
			elif a.echo_hits and not "echo" in events:name="echo"
			elif a.mobs and a.mobs[0].warn>0 and a.mobs[0].warn<0.28 and not "wind" in events:name="wind"
			elif a.shots.any(func(b):return b.has("v")) and j>87 and not "clash" in events:name="clash"
			if name!="":events[name]=j
			await frame("act%d-"%(i+1)+name if name else "")
			if inspect_bullets:inspect(a,i,j)
			j+=1
		print("ROOM ",i+1," frames=",start,"..",frames-1," seed=",SEEDS[i]," events=",events," result=",a.trial_result()," clear=",a.cleared," errors=",a.error)
		if output!="":
			var f=FileAccess.open(output.path_join("keys%d.json"%i),FileAccess.WRITE)
			f.store_string(JSON.stringify(tape))
			f.close()
		if not a.cleared or a.dead or not "tell" in events or not "clash" in events:errors+=1
		for k in (46 if moving else 1):await frame("act%d-clear"%(i+1) if k==0 else "")
		app.free()
		await process_frame
	await create_timer(0.22).timeout
	if inspect_bullets:
		print("PROJECTILE samples=",observed," coincident=",crowded," hidden=",missed)
		if observed<100 or missed>0 or crowded>0:errors+=1
	print("DUELS frames=",frames," FAILED=",errors)
	quit(int(errors>0))
