extends SceneTree
class Board extends Node2D:
	var rig=preload("res://art/company.gd").new()
	var view=0
	func _draw():
		var i=0
		for kind in "hero guest0 guest1 guest2 guest3 guest4 guest5 guest6 guest7 slime wolf shroom bud mage guard drake bat spider snake crab mole stag".split(" "):
			draw_set_transform(Vector2(120+230*(i%6),180+195*floori(i/6.0)),0,Vector2.ONE*1.55)
			rig.actor(self,kind,0.2,false,true,0,view==1,Color.WHITE,view==2)
			i+=1
func _initialize():
	var board=Board.new()
	root.content_scale_size=Vector2i(1380,780)
	root.add_child(board)
	for i in 3:
		board.view=i
		board.queue_redraw()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../../work/v13/pose%d.png"%i)
	quit()
