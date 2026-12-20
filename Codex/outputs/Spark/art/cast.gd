extends RefCounted

func release(c, p:Vector2, dir:Vector2, progress:float, strong:bool, enemy:bool, ranged:bool):
	var t = clampf(progress, 0.0, 1.0)
	if t >= 0.94:
		return
	var f = dir.normalized() if dir != Vector2.ZERO else Vector2.RIGHT
	var side = f.orthogonal()
	var fade = (1.0 - t) * (1.0 - t)
	var sweep = 1.0 - pow(1.0 - t, 4.0)
	var ink = Color(1.0, 0.29, 0.16) if enemy else Color(0.82, 0.96, 1.0)
	var light = Color(1.0, 0.72, 0.49) if enemy else ink
	if strong and not enemy:
		for i in range(5):
			var ray = f.rotated((i - 2) * 0.27)
			var normal = ray.orthogonal()
			var tip = p + ray * (9.0 + 12.0 * sweep + (2 - absi(i - 2)))
			var color = Color(0.35, 0.96, 1.0) if i % 2 == 0 else Color(1.0, 0.79, 0.33)
			var bend = tip - ray * (3.5 * fade)
			var tail = bend - (ray * 5.0 + normal * 2.1) * fade
			c.draw_line(tail, bend, Color(color, 0.26 * fade), 0.55 * fade, true)
			c.draw_line(bend, tip, Color(color, 0.57 * fade), 0.9 * fade, true)
			c.draw_line(bend - normal * fade, bend + normal * fade, Color(color, 0.56 * fade), 0.6 * fade, true)
			# Keep the fading rays, skip subpixel diamonds before their vertices collapse.
			if fade<0.10:continue
			var tip_axis = ray * (2.0 * fade)
			var cross_axis = normal * (1.25 * fade)
			var card = PackedVector2Array([tip + tip_axis, tip + cross_axis, tip - tip_axis, tip - cross_axis])
			c.draw_colored_polygon(card, Color(color, 0.22 * fade))
			card.append(card[0])
			c.draw_polyline(card, Color(color, 0.84 * fade), 0.75 * fade, true)
	elif ranged:
		var hand = p + f * 12.0 + side * 2.0
		c.draw_line(hand - f * fade, hand + f * (4.0 * fade), Color(light, 0.86 * fade), fade, true)
		c.draw_line(hand - side * (2.1 * fade), hand + side * (2.1 * fade), Color(ink, 0.6 * fade), fade, true)
		for i in range(2):
			var start = hand - f * (2.0 + 8.0 * sweep) + side * ((i * 2 - 1) * 2.6)
			c.draw_line(start, start - f * ((4.0 - i) * fade), Color(ink, 0.47 * fade), fade, true)
	elif enemy:
		var head = lerpf(-0.74, 1.15, sweep)
		var span = lerpf(0.52, 1.63, sweep)
		var strip = PackedVector2Array()
		var inner = PackedVector2Array()
		var edge = PackedVector2Array()
		for i in range(11):
			var u = i / 10.0
			var ray = f.rotated(head - span * (1.0 - u))
			var radius = 15.0 + 6.0 * u
			var width = sin(PI * u) * (1.25 + u) * fade
			var outer = p + ray * (radius + width)
			strip.append(outer)
			if i > 0 and i < 10:
				inner.append(p + ray * (radius - width))
			if i >= 7:
				edge.append(outer)
		inner.reverse()
		strip.append_array(inner)
		c.draw_colored_polygon(strip, Color(ink, 0.58 * fade))
		c.draw_polyline(edge, Color(light, 0.84 * fade), 0.85 * fade, true)
		for i in range(3):
			var ray = f.rotated(head - 0.18 - i * 0.22)
			var spark = p + ray * (21.0 + (2.2 - i * 0.45) * sweep)
			c.draw_line(spark - ray * (2.7 * fade), spark, Color(light, 0.74 * fade * sweep), 0.75 * fade, true)
	else:
		var tip = p + f * (12.0 + 6.0 * sweep)
		c.draw_line(tip - (f * 5.0 + side * 3.0) * fade, tip, Color(ink, 0.55 * fade), fade, true)

func charge(c, p:Vector2, dir:Vector2, progress:float, ranged:bool):
	var t = clampf(progress, 0.0, 1.0)
	var glow = smoothstep(0.0, 0.24, t) * (1.0 - smoothstep(0.78, 1.0, t))
	if glow <= 0.0:
		return
	var f = dir.normalized() if dir != Vector2.ZERO else Vector2.RIGHT
	var center = p + f * 7.0 if ranged else p
	var radius = lerpf(15.0 if ranged else 22.0, 4.0, smoothstep(0.0, 1.0, t))
	for i in range(5):
		var ray = f.rotated(-1.65 + i * 0.79 + t * 0.42)
		var mote = center + ray * (radius - (i % 3) * 1.35)
		c.draw_line(mote, mote + ray * (2.2 * glow), Color(1.0, 0.32 + i * 0.07, 0.17, 0.72 * glow), 0.95 * glow, true)
# Local elbow and wrist chain. The wrist pulls the card into the palm before release.
func hand(c,p,dir,wind,release_time,left):
	var shoulder=p+Vector2(-5 if left else 5,-1)
	var amount=smoothstep(0,0.45,maxf(wind,release_time))
	var idle=shoulder+Vector2(-2 if left else 2,5)
	var wrist=idle.lerp(shoulder+dir*(8*release_time+2)-Vector2(0,wind*3),amount)
	var baseline=shoulder.direction_to(wrist)
	var bend=clampf(1.0-shoulder.distance_to(wrist)/12.0,0.0,1.0)
	var hinge=baseline.orthogonal()
	if hinge.y<0:hinge=-hinge
	var elbow=(shoulder+wrist)*0.5+hinge*(0.8+2.1*bend)+Vector2(0,0.65)
	for row in [[5.3,"291e25"],[3.9,"ae8771"],[2.4,"ecd7b1"]]:
		c.draw_polyline(PackedVector2Array([shoulder,elbow,wrist]),Color(Color(row[1]),amount),row[0])
	c.draw_circle(wrist,2.65,Color(Color("402733"),amount))
	c.draw_circle(wrist-Vector2(0,0.6),1.85,Color(Color("995632"),amount))
	if wind>0.02:
		var tip=wrist+dir*2.6
		var x=dir*2.0
		var y=dir.orthogonal()*3.2
		c.draw_colored_polygon(PackedVector2Array([tip+x+y,tip+x-y,tip-x-y,tip-x+y]),Color(Color("ffcf70"),wind))
		c.draw_line(tip-y*0.75,tip+y*0.75,Color(Color("2f5189"),wind),2.5)
		c.draw_circle(tip,0.8,Color(Color("fff9cf"),wind))
