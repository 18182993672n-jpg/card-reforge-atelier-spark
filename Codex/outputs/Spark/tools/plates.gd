extends SceneTree
# Run in a graphical Godot window to regenerate the six card engravings from brass.gd.
const Brass=preload("res://art/brass.gd")
func _init():call_deferred("generate")

func generate():
	var page=SubViewport.new()
	page.size=Vector2i(Brass.CELL*Vector2(3,2)*1.5)
	page.transparent_bg=true
	page.disable_3d=true
	page.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(page)
	var board=Node2D.new()
	page.add_child(board)
	board.scale=Vector2.ONE*1.5
	board.draw.connect(func():
		var art=Brass.new()
		for kind in 3:
			for state in 2:
				var at=Brass.CELL*Vector2(kind,state)+Brass.INSET
				art.face(board,Rect2(at,Vector2(274,374)),kind,state==1)
	)
	board.queue_redraw()
	for n in 3:await RenderingServer.frame_post_draw
	var image=page.get_texture().get_image()
	var result=image.save_png("res://art/plates.png")
	print("Card atlas ",image.get_size()," ",error_string(result))
	quit(int(result!=OK))
