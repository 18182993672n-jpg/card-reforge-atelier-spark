extends RefCounted

# Tailored in the same 100-unit local space as the mesh joints. The long scarf
# pivots at the collar. Each fold lags farther behind the torso on a turn.
const VOILE=Color("122035")
const SEAM=Color("f6ba5b")
const EDGE=Color("472639")
const CLOTH=Color("11696d")
const SILK=Color("32ae98")
const LIGHT=Color("a5ffdb")

func path(c,xf,points,color):
	var v=PackedVector2Array()
	for pt in points:v.append(xf*pt)
	c.draw_colored_polygon(v,color)

func cloth(c,xf,side,back,t,run,phase,strike,flow):
	var root=Vector2(8,-51)
	var pull=clampf(0.14+run*0.45+flow*0.46+strike*0.22,0,1)
	var out=1.0 if side else (0.55 if back else 0.77)
	var a=root
	var b=a+Vector2(-5,6)
	for i in 11:
		var u=(i+1)/11.0
		var ripple=sin(t*4-u*5)+run*1.7*sin(phase-4.4*u)+1.8*flow*sin(t*17-5.0*u)
		var x=(12+u*(10+pull*25))*out+u*1.1*ripple
		var y=(1-pull)*35*u+u*ripple*2.1-1.8*sin(u*PI)+4
		var top=root+Vector2(x,y)
		var bot=top+Vector2(-4,8)*(1.12-0.46*u)
		c.draw_line(xf*a,xf*top,VOILE,2.4)
		c.draw_line(xf*b,xf*bot,VOILE,2.8)
		c.draw_line(xf*((a+b)*0.5),xf*((top+bot)*0.5),CLOTH,5)
		path(c,xf,[a,top,bot],CLOTH)
		path(c,xf,[a,bot,b],CLOTH)
		path(c,xf,[a,top,bot.lerp(top,0.48)],SILK)
		c.draw_line(xf*a,xf*top,SEAM if i>=8 else LIGHT,0.8)
		if i in [7,9]:c.draw_line(xf*top,xf*bot,SEAM,1.4)
		a=top
		b=bot
	path(c,xf,[a,b,(a+b)*0.5+Vector2(5,1)],SEAM)
	if back:
		path(c,xf,[Vector2(-14,-51),Vector2(14,-51),Vector2(12,-30),Vector2(0,-20),Vector2(-12,-30)],VOILE)
		path(c,xf,[Vector2(-12,-49),Vector2(12,-49),Vector2(9,-31),Vector2(0,-23),Vector2(-9,-31)],CLOTH)
		path(c,xf,[Vector2(-8,-49),Vector2(-1,-25),Vector2(-11,-33)],SILK)

func trim(c,xf,side,back,t,strike):
	var z=0.72 if side else 1.0
	var x=-2 if side else 0
	var left=Vector2(x-z*15,-55)
	var right=Vector2(x+z*16,-54)
	var middle=Vector2(x-2,-48)
	for row in [[Vector2(0,2),EDGE,9.0],[Vector2(0,1),CLOTH,7.0],[Vector2(0,-1),SILK,3.0]]:
		var d=row[0]
		c.draw_polyline(PackedVector2Array([xf*(left+d),xf*(middle+d),xf*(right+d)]),row[1],row[2])
	var center=xf*(Vector2(0,-36) if back else (middle+Vector2(0,2)))
	var size=7 if back else 4.2
	for n in 4:
		var ray=xf.basis_xform(Vector2.RIGHT.rotated(n*PI/2))
		var next=xf.basis_xform(Vector2.RIGHT.rotated(n*PI/2+PI/4))
		var other=xf.basis_xform(Vector2.RIGHT.rotated(n*PI/2-PI/4))
		c.draw_colored_polygon(PackedVector2Array([center+ray*size,center+next*size*0.46,center,center+other*size*0.46]),SEAM)
	c.draw_circle(center,2.3,VOILE)
	c.draw_circle(center,1.5+strike*0.5,LIGHT)
	# Brass astrolabe pinned to the hat. Warm kite feather tip.
	var p=xf*Vector2(11 if side else 14,-80)
	c.draw_circle(p,5.0,EDGE)
	c.draw_circle(p,4.2,SEAM)
	c.draw_circle(p,3,VOILE)
	c.draw_circle(p,1.7+0.3*cos(t*4),LIGHT)
