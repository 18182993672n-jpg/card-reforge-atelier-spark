extends SceneTree
# Launch with the Spark project. Fixed simulation steps, real frame intervals.
const Pilot=preload("res://tests/pilot.gd")
var pilot=Pilot.new()
var errors=0

func _init():
	call_deferred("measure")

func measure():
	for i in 3:
		var db=pilot.prepare(i,[1708,1709,1705][i])
		var app=preload("res://main.gd").new()
		db.s.muted=true
		app.db=db
		root.add_child(app)
		app.set_process(false)
		app.set_process_input(false)
		app.command("enter")
		var a=app.trail
		var samples=[]
		for j in 12:await process_frame
		var start=Time.get_ticks_usec()
		var before=start
		for j in 900:
			app.stick=pilot.drive(a,j)
			app._process(pilot.STEP)
			await RenderingServer.frame_post_draw
			var now=Time.get_ticks_usec()
			samples.append((now-before)/1000.0)
			before=now
			if a.cleared or a.dead or app.panel:break
		samples.pop_front()
		samples.sort()
		var n=samples.size()
		if not a.cleared or n<100:errors+=1
		if n:print("Act %d  frames=%d  fps=%.2f  median=%.2fms  p95=%.2fms  p99=%.2fms  peak=%.2fms  clear=%s"%[i+1,n,n*1000.0/samples.reduce(func(a,b):return a+b),samples[n/2],samples[ceili(n*0.95)-1],samples[ceili(n*0.99)-1],samples.back(),a.cleared])
		app.free()
		await process_frame
	await create_timer(0.2).timeout
	quit(int(errors>0))
