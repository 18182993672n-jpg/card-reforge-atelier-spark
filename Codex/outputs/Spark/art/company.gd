extends RefCounted

var animation=preload("res://art/motion.gd").new()
var rigs={}
var costume=preload("res://art/mantle.gd").new()

# Indexed vertex colours only. All joints use a common 100-unit skeleton.
func load_rig(key):
	if rigs.has(key):return rigs[key]
	var file=FileAccess.open("res://art/rigs/"+key+".rig",FileAccess.READ)
	var parts=[]
	if not file:
		push_error("Missing rig "+key)
		return parts
	while file.get_position()<file.get_length():
		var part=file.get_buffer(16).get_string_from_ascii()
		var pivot=Vector2(file.get_float(),file.get_float())
		var count=file.get_32()
		var indices=file.get_32()
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		var xy=file.get_buffer(count*8).to_float32_array()
		var rgb=file.get_buffer(count*4)
		var verts=PackedVector2Array()
		var colors=PackedColorArray()
		verts.resize(count)
		colors.resize(count)
		for j in count:
			verts[j]=Vector2(xy[j*2],xy[j*2+1])
			var pigment=Color8(rgb[j*4],rgb[j*4+1],rgb[j*4+2])
			# Cooler reflected light near the ground, warmer on the upward planes.
			var height=clampf(-(pivot.y+verts[j].y)/100.0,0,1)
			var grade=Color("cbd4e6").lerp(Color("fff8ef"),smoothstep(0.0,0.56,height))
			colors[j]=(pigment*grade).lerp(Color("494055"),0.065)
		arrays[Mesh.ARRAY_VERTEX]=verts
		arrays[Mesh.ARRAY_COLOR]=colors
		arrays[Mesh.ARRAY_INDEX]=file.get_buffer(indices*4).to_int32_array()
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		parts.append([part,pivot,mesh])
	rigs[key]=parts
	return parts

func actor(c,kind,t,walk,left,action,side,tint=Color.WHITE,rear=false,cycle=-1.0,wind=0.0,blend=1.0,flow=0.0):
	var parts=load_rig(kind+str(2 if rear else int(side)))
	var pose=animation.pose(kind,"body",t,walk,action,side,cycle,wind,blend)
	var base=Transform2D(pose.z,Vector2(pose.x,pose.y-35)).translated_local(Vector2(0,35))
	if kind in ["slime","shroom","bud"]:
		var bound=absf(sin(cycle))*blend if walk else 0.0
		var squash=0.023*sin(t*4.1)+wind*0.1-action*0.07
		if walk:squash+=0.065*blend-bound*0.12
		base=base.scaled(Vector2(1+squash,1-squash))
		base.origin.y-=bound*5
	if kind=="spider":
		base.y.x+=0.026*sin(cycle*2)*blend
		base.origin.y-=1.4*absf(sin(cycle*2))*blend
	if kind=="snake":
		base.x.y+=0.025*sin(t*5)
		base.y.x+=0.06*sin(cycle)*blend
	if kind=="hero" and flow>0:
		base.y.x+=flow*0.10
		base.origin.y+=flow*2.1
	if not left:base=base.scaled(Vector2(-1,1))
	if kind=="hero" and not rear and tint.a>0.5:
		costume.cloth(c,base,side,false,t,blend if walk else 0.0,cycle,action,flow)
	for part in parts:
		# The drawn casting arm replaces the rig sleeve during the throw.
		if kind=="hero" and not side and not rear and part[0]=="arm_l" and maxf(action,wind)>0.25:continue
		var delta=Vector3.ZERO
		if part[0]!="body":
			delta=animation.pose(kind,part[0],t,walk,action,side,cycle,wind,blend)
			if part[0].begins_with("arm"):delta.z*=0.48
			if part[0].begins_with("wing"):delta.z*=0.47
		var local=Transform2D(delta.z,part[1]+Vector2(delta.x,delta.y))
		c.draw_mesh(part[2],null,base*local,tint)

	if kind=="hero" and tint.a>0.5:
		if rear:costume.cloth(c,base,side,true,t,blend if walk else 0.0,cycle,action,flow)
		costume.trim(c,base,side,rear,t,action)
