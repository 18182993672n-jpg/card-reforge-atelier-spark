extends RefCounted
# Screen-space caption packing. Keep the hero and the collision marker clear,
# including when the boss is in front or a number is clamped by the top bar.
var occupied=[]
var hero=Rect2()

func reset(feet:Vector2):
	hero=Rect2(feet-Vector2(74,173),Vector2(148,235))
	occupied.clear()

func place(origin:Vector2,width:float,boss:bool) -> Vector2:
	var size=Vector2(width+16,40)
	var box=Rect2(Vector2.ZERO,size)
	var edge=Vector2(20,158 if boss else 99)+size/2
	var limit=Vector2(1780,714)-size/2
	origin=origin.clamp(edge,limit)
	var sign_x=1 if origin.x>hero.get_center().x else -1
	for col in [0,sign_x,-sign_x,2*sign_x,-2*sign_x]:
		for row in [0,-1,1,-2,2,-3,3,-4,4]:
			var mid=(origin+Vector2(col*150,row*42)).clamp(edge,limit)
			box.position=mid-size/2
			if box.intersects(hero):continue
			if occupied.any(func(r):return box.intersects(r)):continue
			occupied.append(box)
			return mid
	# Crowded scenes can overlap secondary numbers, never the player.
	var x=hero.end.x+size.x/2+8 if hero.get_center().x<900 else hero.position.x-size.x/2-8
	return Vector2(x,origin.y).clamp(edge,limit)
