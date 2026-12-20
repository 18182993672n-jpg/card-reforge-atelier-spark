extends SceneTree
# Compare animated card faces against the same raw drawing used by the atlas tool.
const Studio=preload("res://studio.gd")
const App=preload("res://main.gd")
var failed=0
var count=0
var app
func check(ok,what):
	count+=1
	if not ok:
		printerr("FAIL ",what)
		failed+=1

func _init():call_deferred("play")

func draw():
	for j in 3:
		app.queue_redraw()
		await RenderingServer.frame_post_draw

func difference(old,new,region):
	var scale=Vector2(old.get_size())/Vector2(1800,810)
	var n=0
	var delta=0.0
	for y in range(int(region.position.y*scale.y),int(region.end.y*scale.y),2):
		for x in range(int(region.position.x*scale.x),int(region.end.x*scale.x),2):
			var a=old.get_pixel(x,y)
			var b=new.get_pixel(x,y)
			delta+=absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)
			n+=3
	return delta/n

func slots(total):
	app.command("slot",total-1)
	await draw()
	check(app.baked=="draft%d"%total,"updated size")
	check(app.focus==total-1,"focus")
	var buttons=app.hot.filter(func(b):return b[1]=="slot")
	check(buttons.size()==total,"target count")
	for i in total:
		var r=app.forge_art.slot_rect(total,i)
		check(buttons.any(func(b):return b[0].is_equal_approx(r) and b[2]==i),"hit target matches plate")
		check(Rect2(17,266,731,517).encloses(r),"slot inside case")

func play():
	var originals=[]
	var regions=[]
	for mode in [false,true]:
		app=App.new()
		app.db=Studio.new()
		app.cached=mode
		app.db.s.muted=true
		root.add_child(app)
		app.set_process(false)
		app.set_process_input(false)
		app.touch_ui=mode
		check(app.shortcut("试打","T")==("试打" if mode else "试打   ·   T"),"context-sensitive keys")
		app.command("enter")
		app.command("help")
		await draw()
		check(app.panel=="help","instructions")
		app.command("close")
		app.command("forge")
		app.t=2.0
		var rest
		for kind in [-1,0,1,2]:
			app.mouse=Vector2(416+484*kind,415)
			await draw()
			var pic=root.get_texture().get_image()
			if kind==-1:
				rest=pic
				regions=app.hot.filter(func(b):return b[1]=="buy" and b[0].size.y>300).map(func(b):return b[0])
				check(regions.size()==3,"three illustrated cards")
			else:
				check(difference(rest,pic,regions[kind])>0.001,"visible focus")
				check(difference(rest,pic,regions[(kind+1)%3])<0.0001,"hover only one")
			if not mode:originals.append(pic)
			else:
				var source=originals.pop_front()
				for r in regions:
					var delta=difference(source,pic,r)
					check(delta<0.052,"engraving faithful %.4f"%delta)
		if mode:
			var db=app.db
			db.rng.seed=1701
			app.command("buy",8)
			await slots(8)
			db.put(db.s.draft,0,"tech_bro")
			await slots(11)
			db.remove_empty_slot(db.s.draft,10)
			await slots(10)
			app.command("marks")
			await draw()
			check(app.baked=="draft10" and not app.hot.any(func(v):return v[1]=="slot"),"modal covers slots")
			app.command("close")
			await slots(10)
			check(app.halo_mask.get_image().get_pixel(96,96).a>0.96,"halo center")
			check(app.halo_mask.get_image().get_pixel(0,0).a<0.01,"halo transparent corner")
			check(app.disc_mask.get_image().get_pixel(168,96).a>0.98,"enemy shot solid fill")
		app.db=preload("res://tests/pilot.gd").new().prepare(0,1708)
		app.db.s.muted=true
		app.command("enter")
		app.stick=Vector2.RIGHT
		app.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		check(not app.panel and app.axis()==Vector2.RIGHT,"replay stays deterministic")
		app.set_process_input(true)
		app.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		check(app.panel=="pause" and app.stick==Vector2.ZERO,"normal game pauses and clears input")
		app.free()
		await process_frame
	await create_timer(0.1).timeout
	print("SURFACES=",count," FAILED=",failed)
	quit(int(failed>0))
