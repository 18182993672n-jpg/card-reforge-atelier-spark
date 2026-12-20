extends SceneTree
const Pilot=preload("res://tests/pilot.gd")
var app
var failures=0
var output=OS.get_environment("SPARK_CAPTURE")
func _init():
	call_deferred("run")

func check(ok,label):
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func sample(target):
	var calls=0
	for i in 11:
		app.queue_redraw()
		await RenderingServer.frame_post_draw
		if i>2:calls+=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var img=root.get_texture().get_image()
	if output!="":img.save_png(output.path_join(target+".png"))
	return [calls/8.0,img]

func run():
	var original=[]
	var pilot=Pilot.new()
	for cached in [false,true]:
		app=preload("res://main.gd").new()
		app.cached=cached
		app.db=pilot.prepare(2,1705)
		app.db.s.muted=true
		root.add_child(app)
		app.set_process(false)
		for page in ["cover","shop","fight","pause","forge","draft"]:
			if page=="fight":app.room()
			elif page=="pause":app.command("pause")
			elif page=="forge":
				app.screen("shop")
				app.command("forge")
			elif page=="draft":
				app.db=Pilot.Studio.new()
				app.db.rng.seed=1701
				app.command("buy",8)
			else:app.screen(page)
			var result=await sample(page+str(cached))
			if not cached:original.append(result)
			else:
				var prev=original.pop_front()
				var delta=0.0
				var points=0
				for x in range(0,result[1].get_width(),7):
					for y in range(0,result[1].get_height(),7):
						var a=prev[1].get_pixel(x,y)
						var b=result[1].get_pixel(x,y)
						delta+=absf(a.r-b.r)+absf(a.g-b.g)+absf(a.b-b.b)
						points+=3
				print("BACKDROP ",page," original=",prev[0]," cached=",result[0]," mean_channel_delta=",delta/points)
				check(delta/points<0.046,"visible image equivalent "+page)
				if page in ["fight","shop","forge","draft"]:check(prev[0]>result[0] and result[0]>0,"reduced draw calls "+page)
		if cached:
			app.db=pilot.prepare(2,1705)
			app.db.s.muted=true
			app.room()
			for point in [Vector2(-238,132),Vector2(703,130),Vector2(213,-155),Vector2(244,408),Vector2(224,134)]:
				app.trail.camera=point
				app.position_camera()
				check(app.cache_bounds.encloses(Rect2(-app.scenery.position,Vector2(1800,810))),"camera "+str(point))
				await RenderingServer.frame_post_draw
		app.free()
		await process_frame
	await create_timer(0.15).timeout
	print("BACKDROP FAILED=",failures)
	quit(int(failures>0))
