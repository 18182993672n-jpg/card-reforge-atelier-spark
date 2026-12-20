extends SceneTree

class Stage extends Node2D:
	var rig=preload("res://art/company.gd").new()
	var cast=preload("res://art/cast.gd").new()
	var font=preload("res://type/Body.otf")
	func _draw():
		draw_rect(Rect2(0,0,1800,810),Color("11151f"))
		for row in 3:
			for i in 6:
				var x=40+i*288
				var y=25+row*260
				var foot=Vector2(x+143,y+220)
				draw_set_transform(Vector2.ZERO)
				draw_rect(Rect2(x,y,276,243),Color("222737") if i%2==0 else Color("292534"))
				draw_line(foot-Vector2(130,0),foot+Vector2(130,0),Color("665455"),1)
				draw_circle(foot-Vector2(0,92),88,Color("354150"))
				var scale=Vector2.ONE*1.86
				var wind=[0.0,0.0,0.45,1.0,0.0,0.0][i]
				var strike=[0.0,0.0,0.0,0.0,0.98,0.26][i]
				var action="ABC"[row]+str(i+1)
				draw_string(font,Vector2(x+13,y+29),action,HORIZONTAL_ALIGNMENT_LEFT,100,22,Color("f4cd86"))
				var side=row==1
				var rear=row==2
				draw_set_transform(foot,0,scale)
				rig.actor(self,"hero",i*0.14,i in [1,2],true,strike,side,Color.WHITE,rear,i*1.71,wind,1.0)
				if i>1 and not rear:
					draw_set_transform(foot,0,Vector2.ONE*4.0)
					var dir=Vector2.LEFT if side else Vector2(-0.5,0.86)
					cast.hand(self,Vector2(0,-16),dir,wind,strike,true)
					if strike:cast.release(self,Vector2(0,-14),dir,1.0-strike,true,false,true)
		draw_set_transform(Vector2.ZERO)
func _initialize():
	var stage=Stage.new()
	root.add_child(stage)
	await RenderingServer.frame_post_draw
	var folder=OS.get_environment("SPARK_CAPTURE")
	if folder!="":root.get_texture().get_image().save_png(folder.path_join("actions.png"))
	stage.free()
	quit()
