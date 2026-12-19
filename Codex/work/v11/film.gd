extends SceneTree
func _initialize():
	call_deferred("film")
func film():
	var game=load("res://atelier.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.demo=false
	game.db.s.muted=true
	game.command("enter")
	game.hero=Vector2(305,183)
	game.wait=0
	for frame in 300:
		if frame==100:
			game.command("forge")
			game.command("buy",5)
			game.command("practice")
		if frame<100:
			game.stick=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT][frame/25]
		else:
			game.stick=[Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP][(frame-100)/25]
			if frame==147:game.trail.burst()
			if frame==205:game.trail.dash()
		game._process(1.0/30)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("res://../../work/v11/frames/%03d.jpg"%frame,0.96)
		if frame%30==0:print(frame," ",game.page," ",game.panel)
	quit()
