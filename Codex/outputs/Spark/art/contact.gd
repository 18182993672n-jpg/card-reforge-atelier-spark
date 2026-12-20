extends RefCounted
# World coordinates throughout, including the collision pivot under the boots.
const WHITE=Color("fff5ce")
const RED=Color("ff5948")
const DARK=Color("291423")
const MINT=Color("74ffdc")
const GOLD=Color("ffbf50")
const SKY=Color("6be3ff")
const PURPLE=Color("d9a4ff")

func spike(c,p,f,h,w,color):
	var v=f.orthogonal()*w
	c.draw_colored_polygon(PackedVector2Array([p-v,p+f*h,p+v]),color)

func danger(c,a,event):
	if not event:return
	var target=a.pos
	var bad=event.danger
	var tone=RED if bad else MINT
	var phase=clampf(event.time/event.full,0,1)
	var r=13+4*phase
	for i in 4:
		var ray=Vector2.RIGHT.rotated(i*PI*0.5)
		var p=target+ray*r
		var tip=ray if not bad else -ray
		spike(c,p,tip,6,4.4,DARK)
		spike(c,p+tip,tip,4,3.1,tone)
	if bad:
		c.draw_arc(target,r,-PI/2,-PI/2+TAU*phase,36,DARK,2.6,true)
		c.draw_arc(target,r,-PI/2,-PI/2+TAU*phase,36,WHITE,1.15,true)
		c.draw_line(target-Vector2(0,57),target-Vector2(0,51),DARK,5)
		c.draw_line(target-Vector2(0,57),target-Vector2(0,51),WHITE,2.6)
		c.draw_circle(target-Vector2(0,47),1.6,RED)

func telegraph(c,m,ray,length,progress):
	if length<=5:return
	var end=m.p+ray*length
	var f=clampf(progress,0,1)
	c.draw_line(m.p,end,Color(DARK,0.32+0.37*f),2.6)
	c.draw_line(m.p,end,Color(RED,0.45+0.48*f),1.15)
	for i in range(1,ceili(length/47.0)):
		var at=m.p+ray*(47*i-21+f*15)
		c.draw_line(at-ray*3+ray.orthogonal()*2.3,at,Color(WHITE,0.66),0.88)
		c.draw_line(at-ray*3-ray.orthogonal()*2.3,at,Color(WHITE,0.66),0.88)
	if f>0.76:c.draw_line(end-ray*5,end,WHITE,1.4)

func floor_magic(c,a):
	if a.pulse!=null:
		var r=a.cfg.pulse_radius
		var f=1-a.pulse.left/a.cfg.pulse_delay
		for j in 12:
			var ray=Vector2.RIGHT.rotated(j*TAU/12)
			var tip=a.pulse.center+ray*r
			spike(c,tip,-ray,7+f*10,3.2,Color(RED,0.8))
			spike(c,tip,-ray,4+f*6,1.6,WHITE)
	if a.trap and a.chapter==1:
		var f=1-a.trap.time/a.trap.full
		for area in a.trap.zones:
			var horiz=area.size.x>area.size.y
			var n=Vector2.DOWN if horiz else Vector2.RIGHT
			var axis=Vector2.RIGHT if horiz else Vector2.DOWN
			var h=area.size.dot(n)*0.5
			for i in range(9,int(area.size.dot(axis)),21):
				for side in [-1,1]:
					var p=area.position+axis*i+n*h*(1+side)
					if Rect2(16,32,416,208).has_point(p):
						spike(c,p,-side*n,4+9*f,4,Color(WHITE,0.86))
	if a.trap and a.chapter==2:
		var center=a.trap.safe
		var r=a.trap.radius
		for j in 4:
			var ray=Vector2.UP.rotated(j*PI/2)
			for k in 2:
				var p=center+ray*(r-10-7*k)
				c.draw_polyline(PackedVector2Array([p+ray.orthogonal()*4,p-ray*4,p-ray.orthogonal()*4]),MINT,1.6)
		c.star(center,8,WHITE)

func status(c,m,t,lift):
	var p=m.p-Vector2(0,lift)
	if m.ice>0:
		for i in 5:
			var root=p+Vector2(i*6-12,-1)
			var dir=Vector2.UP.rotated((i-2)*0.32)
			var h=9+(i*19%8)
			spike(c,root,dir,h,3.2,Color(SKY,0.74))
			c.draw_line(root,root+dir*h,WHITE,0.9)
	if m.shock>0:
		var ray=Vector2.RIGHT.rotated(floorf(t*9)*1.45)
		var mid=p-Vector2(0,14)
		c.draw_polyline(PackedVector2Array([mid+ray*18,mid+ray*12+ray.orthogonal()*6,mid+ray*14+ray.orthogonal()*7,mid+ray.orthogonal()*16]),GOLD,1.25)
	if m.burn>0 or m.poison>0:
		for j in 5:
			var phase=fposmod(j*0.39+t*1.75,1)
			var v=p+Vector2((13 if j%2 else -13)+3*sin(j+phase*4),-3-phase*21)
			if m.burn>0:spike(c,v,Vector2.UP,3+(1-phase)*6,2,Color(GOLD if j%2 else RED,1-phase))
			if m.poison>0:c.draw_arc(v-Vector2(3,2),2.4,0,TAU,10,Color("a9f45e",1-phase),1)

func draw(c,a,motion):
	for fx in a.cues:
		var f=fx.age/0.38
		var alpha=(1-f)*(1-f)
		var sweep=1-pow(1-f,3)
		var p=fx.p
		var dir=fx.dir
		if fx.kind in ["thorn","rose"]:
			var r=a.cfg.pulse_radius if fx.kind=="thorn" else 34
			for i in (18 if motion else 6):
				var ray=Vector2.RIGHT.rotated(i*2.39996)
				var at=p+ray*r*(0.4+0.56*fmod(i*0.37,1.0))
				spike(c,at,Vector2.UP.rotated(ray.x*0.48),5+19*sweep,4.0,Color(RED,1-f))
				c.draw_line(at,at-Vector2(0,12*sweep),Color(WHITE,alpha),1)
			continue
		if fx.kind=="dash":
			if not motion:continue
			for side in [-1,1]:
				var at=p-Vector2(0,10)+dir.orthogonal()*side*(7+7*sweep)
				spike(c,at,dir,12+23*sweep,1.8,Color(MINT,alpha))
			continue
		if fx.kind=="claw":
			for j in 3:
				var start=p+dir.orthogonal()*(j-1)*6+dir*9
				spike(c,start,dir,16+8*sweep,2,Color(RED,alpha))
			continue
		if fx.kind in ["ward","perfect"]:
			var r=10+20*sweep
			for j in 8:
				var ray=Vector2.RIGHT.rotated(j*PI/4+0.22*sweep)
				var center=p+ray*r
				c.draw_arc(p,r,ray.angle(),ray.angle()+0.46,9,Color(MINT,1-f),1.7)
				spike(c,center,ray,5,2,Color(WHITE,alpha))
			continue
		if f>0.74:continue
		var hue={"hit":MINT,"crit":GOLD,"fan":GOLD,"meteor":WHITE,"wound":RED,"echo":PURPLE}[fx.kind]
		var big=fx.kind in ["crit","wound","meteor"]
		var n=8 if motion and big else 4
		if motion and big:c.glow(p,21,hue,0.65*alpha)
		for j in n:
			var ray=dir.rotated(TAU*j/n+0.34)
			var at=p+ray*(3+sweep*(10 if big else 5))
			var h=(16 if j%2==0 else 7)*(1.15 if big else 0.78)
			spike(c,at,ray,h,1.8,Color(hue,alpha))
			c.draw_line(at,at+ray*h*0.56,Color(WHITE,alpha),1.1)

func lamp(c,a):
	var p=a.lamps[a.lit]
	var r=a.cfg.pilgrimage.radius
	var hue=GOLD
	c.draw_circle(p,r,Color("ffcf532a"))
	for i in 4:
		var angle=i*PI*0.5
		c.draw_arc(p,r,angle,angle+1.2,12,DARK,2.4)
		c.draw_arc(p,r,angle,angle+1.2,12,hue,1.4)
	var dir=a.pos.direction_to(p)
	for j in 2:
		var at=p-dir*(r+6+6*j)
		spike(c,at,dir,4,3.4,hue)
	c.lantern_art.lamp(c,p-Vector2(0,10+2*sin(a.age*3)),0.49,true,a.age,GOLD)
