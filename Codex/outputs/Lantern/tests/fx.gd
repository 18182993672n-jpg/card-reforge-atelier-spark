extends SceneTree

class CanvasProbe:
	var failed=0
	var total=0
	func draw_line(_a,_b,_c,_width,_aa):
		pass
	func draw_polyline(_pts,_color,_width,_aa):
		pass
	func draw_colored_polygon(points,_color):
		total+=1
		if Geometry2D.triangulate_polygon(points).is_empty():failed+=1

func _init():
	var canvas=CanvasProbe.new()
	var cast=preload("res://art/cast.gd").new()
	for origin in [Vector2(173,227),Vector2(224,134),Vector2(414,233)]:
		for angle in 24:
			for step in 100:
				var f=Vector2.RIGHT.rotated(TAU*angle/24.0)
				cast.release(canvas,origin,f,step/100.0,true,false,true)
				cast.release(canvas,origin,f,step/100.0,false,true,false)
	print("FX=",canvas.total," FAILED=",canvas.failed)
	quit(int(canvas.failed>0 or not canvas.total))
