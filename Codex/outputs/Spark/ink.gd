extends Node2D

const GOLD=Color("f5c579")
const BONE=Color("fff0cb")
const SOFT=Color("bdb4ba")
const JADE=Color("76e6cd")
const PINK=Color("ff9388")
const VIOLET=Color("c5a3ff")
const INK=Color("17151a")
const EDGE=Color("876047")
const PANEL=Color("232028")
const HUE={"positive":JADE,"negative":PINK,"chaos":VIOLET}
const STARS=[JADE,GOLD,VIOLET]
var font=preload("res://type/Body.otf")
var serif=preload("res://type/Title.ttf")
var hot=[]
var mouse=Vector2(-10,-10)
var t=0.0


var ruins=preload("res://art/ruins.gd").new()
var portals=preload("res://art/portals.gd").new()
var dial=preload("res://art/dial.gd").new()
const ZOOM=2.95
var map_open=false
var loot_text=""
var loot_timer=0.0
var scenery=Node2D.new()
var backdrop
var still
var plate
var touch_ui=OS.has_feature("mobile")
var cached=true
var baked=""
var cache_bounds=Rect2()
var db
var trail
var practice=false
var page="cover"
var panel=""
var flash=0.0
var focus=0
var layer=0
var selected=0
var price=1
var toast=""
var ttl=0.0
var shake=Vector2.ZERO
var people=[]
var hero=Vector2(46,161)
var walk=false
var shop_phase=0.0
var shop_side=false
var shop_pace=0.0
var cast_art=preload("res://art/cast.gd").new()
var face=false
var pad=Vector2.ZERO
var stick=Vector2.ZERO
var drag=-1

var mentor=preload("res://art/mentor.gd").new()
var lantern_art=preload("res://art/lantern.gd").new()
var folk=preload("res://art/company.gd").new()
var beast=preload("res://art/beast.gd").new()
var goods=preload("res://art/goods.gd").new()
var hall=preload("res://art/hall.gd").new()
var forge_art=preload("res://art/forge.gd").new()
var brass=preload("res://art/brass.gd").new()
var nav=preload("res://art/route.gd").new()
var lane=[]
var back_view=false
var offset=0
var card_faces=preload("res://art/plates.png")
var cover_art=preload("res://art/camp_hd.png")
var locals=[
	{"kind":"guest2","p":Vector2(423,230),"back":false,"face":true,"walk":false},
	{"kind":"guest0","p":Vector2(331,200),"back":false,"face":true,"walk":false},
	{"kind":"guest4","p":Vector2(272,192),"back":true,"face":false,"walk":false},
	{"kind":"guest3","p":Vector2(322,90),"back":false,"face":false,"walk":false},
	{"kind":"guest6","p":Vector2(184,102),"back":false,"face":true,"walk":false},
	{"kind":"guest1","p":Vector2(350,136),"back":false,"face":true,"walk":false},
	{"kind":"guest7","p":Vector2(222,178),"back":true,"face":false,"walk":false}
]

func prepare():
	font.fallbacks=[preload("res://type/Story.ttf")]
	serif.fallbacks=font.fallbacks
	add_child(scenery)
	scenery.show_behind_parent=true
	scenery.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	# A CanvasItem retains draw commands, but still submits all of them every frame.
	# Rasterise only the static architecture. The camera, lamps and actors stay live.
	if not cached or DisplayServer.get_name()=="headless":
		backdrop=scenery
	else:
		still=SubViewport.new()
		still.disable_3d=true
		still.render_target_update_mode=SubViewport.UPDATE_DISABLED
		still.gui_disable_input=true
		add_child(still)
		backdrop=Node2D.new()
		backdrop.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		still.add_child(backdrop)
		plate=Sprite2D.new()
		plate.centered=false
		plate.texture=still.get_texture()
		scenery.add_child(plate)
	backdrop.draw.connect(background)
	rebuild_scene()

func layer_name():
	if panel in ["forge","marks","guide"]:
		return "draft%d"%db.s.draft.ids.size() if db.s.draft else "buy"
	return page

func sync_scene():
	if layer_name()!=baked:rebuild_scene()

func position_camera():
	scenery.position=world_origin()
	if still and not cache_bounds.encloses(Rect2(-scenery.position,Vector2(1800,810))):
		rebuild_scene()

func rebuild_scene():
	baked=layer_name()
	if still:
		# Room camera can travel into a corridor before crossing the next threshold.
		var bounds=Rect2(0,0,1800,810)
		if page=="fight":
			var corner=-world_origin()
			var margin=Vector2(1440,1130)
			# A doorway changes the room origin before the camera catches up.
			bounds=Rect2(Vector2(-956,-625).clamp(corner-margin,corner),bounds.size+margin)
		cache_bounds=bounds
		var scale_factor=0.78 if OS.has_feature("mobile") else 1.0
		still.size=Vector2i((bounds.size*scale_factor).ceil())
		backdrop.scale=Vector2.ONE*scale_factor
		backdrop.position=-bounds.position*scale_factor
		plate.position=bounds.position
		plate.scale=Vector2.ONE/scale_factor
		still.render_target_update_mode=SubViewport.UPDATE_ONCE
	backdrop.queue_redraw()

func background():
	if baked=="buy":
		brass.desk_base(backdrop)
		brass.header_base(backdrop)
	elif baked.begins_with("draft"):
		forge_art.desk_base(backdrop,int(baked.trim_prefix("draft")))
		brass.header_base(backdrop)
	elif page=="cover":
		var ratio=810.0/cover_art.get_height()
		var w=cover_art.get_width()*ratio
		backdrop.draw_texture_rect(cover_art,Rect2((1800-w)/2.0,0,w,810),false)
	elif page=="shop":
		backdrop.draw_set_transform(Vector2.ZERO,0,Vector2(3,3))
		hall.base(backdrop)
		goods.furniture(backdrop)
	else:
		var graph=trail.atlas
		backdrop.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		backdrop.draw_rect(Rect2(-1800,-1300,3600,2600),Color("100f1c"))
		for i in 480:
			var pos=Vector2(posmod(i*12347,2699)-1300,posmod(i*4777,1943)-900)
			backdrop.draw_rect(Rect2(pos,Vector2(3,3)),Color("49415a"))
		for i in graph.rooms.size():
			var node=graph.rooms[i]
			var delta=node.cell-trail.room.cell
			if absf(delta.x)+absf(delta.y)>1:continue
			var start=delta*graph.PITCH*ZOOM
			backdrop.draw_set_transform(start,0,Vector2.ONE*ZOOM)
			ruins.room(backdrop,node.theme,node.style,node.doors.keys(),node.boxes,i==trail.run.step)
			for k in node.doors:
				if k in ["E","S"] and (i==trail.run.step or node.doors[k]==trail.run.step):
					portals.corridor(backdrop,node.theme,k)
			if i!=trail.run.step:backdrop.draw_rect(Rect2(0,0,448,256),Color("0e10178c"))

func scope(dx):
	offset=dx
	draw_set_transform(Vector2(dx,0),0,Vector2.ONE)

func medallion(x,y,w,title,cmd,accent=GOLD):
	var hover=Rect2(x,y,w,54).has_point(mouse)
	var r=Rect2(x,y,w,54)
	var points=PackedVector2Array()
	for v in [Vector2(9,0),Vector2(w-9,0),Vector2(w,9),Vector2(w,45),Vector2(w-9,54),Vector2(9,54),Vector2(0,45),Vector2(0,9),Vector2(9,0)]:points.append(r.position+v)
	draw_colored_polygon(points.slice(0,8),Color("5c3424") if hover else Color("221819e9"))
	draw_polyline(points,Color("120c11"),6)
	draw_polyline(points,accent if hover else Color("a17749"),2)
	for k in [x+9,x+w-9]:
		star(Vector2(k,y+27),4,accent)
	label(x+14,y+26,w-28,title,23,accent,1)
	hit(x-3,y-4,w+6,62,cmd)

func cover():
	for j in 60:
		var fade=pow(1.0-j/60.0,1.6)
		rect(0,807-j*3,1800,3,Color(0.055,0.029,0.046,0.86*fade))
		rect(0,j*2,1800,2,Color(0.06,0.03,0.07,0.53*fade))
	var msg="卡牌词条重铸大师"
	draw_string_outline(serif,Vector2(48,65),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,44,4,Color("23121790"))
	draw_string(serif,Vector2(48,65),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,44,Color("fff1d7"))
	var start="点击屏幕进入店铺" if not db.s.run else "点击屏幕继续出征"
	label(619,752,562,start,32,Color("fff1d7"),1,serif)
	hit(0,0,1800,810,"enter")
	label(701,687,398,"星火    ·    "+ProjectSettings.get_setting("application/config/version"),23,GOLD,1,serif)
	label(28,753,156,"玩法手册",24,BONE,1,serif)
	hit(12,703,190,107,"help")
	label(1616,753,156,"声音"+("关" if db.s.muted else "开"),24,BONE,1,serif)
	hit(1598,703,190,107,"mute")

func speech(p,txt):
	var w=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+33
	var x=clampf(p.x+16,15,1785-w)
	var y=p.y-184
	var style=StyleBoxFlat.new()
	style.bg_color=Color("f4dfbd")
	style.set_border_width_all(2)
	style.border_color=Color("54382a")
	style.set_corner_radius_all(7)
	style.shadow_size=4
	style.shadow_color=Color("110f1666")
	draw_style_box(style,Rect2(x,y,w,45))
	var pts=PackedVector2Array([Vector2(x+12,y+42),Vector2(x+11,y+55),Vector2(x+27,y+42)])
	draw_colored_polygon(pts,Color("f4dfbd"))
	draw_string(font,Vector2(x+16,y+29),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color("3d281e"))

const LANTERNS=[Vector2(55,23),Vector2(129,23),Vector2(317,23),Vector2(391,23)]
const SHOP_LIGHTS=[Vector2(129,37),Vector2(204,38),Vector2(536,117),Vector2(566,119),Vector2(39,132),Vector2(43,58)]

func light_at(p,theme):
	var shop=theme=="shop"
	var mine=theme=="mine"
	var wash={"mine":Color("dbdaff"),"forest":Color("e1f1ee"),"boss":Color("ffdfd5"),"shop":Color("ffebd6")}[theme]
	var direction=Vector2(-0.48,0.86)
	var brightest=0.0
	var tint=Color.WHITE
	for source in (SHOP_LIGHTS if shop else LANTERNS):
		var delta=p-source
		var power=1.0-smoothstep(12,115 if shop else 146,delta.length())
		direction+=delta.normalized()*power*1.7
		if power>brightest:
			brightest=power
			tint=Color(1.14,0.94,1.28) if mine else Color(1.24,1.04,0.84)
			if shop and source.y==58:tint=Color(0.78,1.06,1.32)
	if not shop:
		for b in trail.room.boxes:
			var gap=p.distance_to(p.clamp(b.position,b.end))
			wash=wash.lerp(Color("b5aed9") if mine else Color("b2becd"),0.39*(1-smoothstep(4,22,gap)))
	return [wash.lerp(tint,brightest*(0.85+0.045*sin(t*4+p.x*0.07))),direction.normalized()]

func footprint(p,r,light,flying=false):
	# Penumbra, projected shade, and narrow contact band at the soles.
	var drift=light[1]*Vector2(0.61,0.27)*r
	var opacity=0.48 if flying else 1.0
	for i in range(5,0,-1):
		var k=i*0.2
		var center=p+drift*(0.12+k*0.70)
		var width=r*(0.62+k*0.77)
		var depth=width*0.32
		draw_colored_polygon(PackedVector2Array([center+Vector2(-width,0),center+Vector2(-width*0.63,-depth),center+Vector2(width*0.63,-depth),center+Vector2(width,0),center+Vector2(width*0.63,depth),center+Vector2(-width*0.63,depth)]),Color(0.036,0.028,0.095,0.092*opacity))
	if not flying:
		for j in range(3):
			var w=r*(1-j*0.16)
			rect(p.x-w,p.y-2+j*0.7,w*2,4-j,Color("100e1a39"))

func store_view():
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*3)
	hall.live(self,t)
	var stock=[]
	for c in db.group("listed"):stock.append(STARS[[3,5,8].find(c.base)])
	goods.stock(self,t,stock)
	var crowd=people.duplicate()
	crowd.append_array(locals)
	crowd.append({"p":hero,"kind":"hero","face":face,"walk":shop_pace>0,"back":back_view,"side":shop_side,"cycle":shop_phase,"pace":shop_pace})
	crowd.sort_custom(func(a,b):return a.p.y<b.p.y)
	for a in crowd:footprint(a.p,9,light_at(a.p,"shop"))
	for light in SHOP_LIGHTS:
		glow(light,49,Color("ffae49") if light.y!=58 else Color("408bff"),0.21 if light.y!=58 else 0.36)
	for i in range(9):
		var fade=Color(0.09,0.04,0.09,0.026)
		rect(0,0,600,2+i*4,fade)
		rect(0,267-i*5,600,3+i*5,fade)
		rect(0,0,5+i*6,270,fade)
		rect(595-i*6,0,5+i*6,270,fade)
	for a in crowd:
		var z=1.39 if a.kind=="hero" else 1.21
		var p=(a.p*3).round()
		draw_set_transform(p,0,Vector2.ONE*z)
		folk.actor(self,a.kind,t+float(a.kind.hash()%100)*0.1,a.walk,a.face,0,a.get("side",false) and not a.get("back",false),light_at(a.p,"shop")[0],a.get("back",false),a.get("cycle",0.0),0,a.get("pace",1.0))
	scope(0)
	var first=db.s.next==1
	if not mentor.active(db) and (first or t<18.0) and fmod(t,15.0)<9.0:
		speech(locals[2].p*3-Vector2(50,0),"左边能制卡？" if first else "最近怎么样？")
		speech(locals[1].p*3,"还能免费试打。" if first else "还好。")
	for a in people:
		if a.line!="" and a.p.x<490 and a.p.y>66 and (a.p.x<223 or a.p.x>386 or a.stage==1):speech(a.p*3,a.line)
	star(hero*3-Vector2(0,123+sin(t*4)*4),10,Color("fff2b3"))
	for emblem in [[139,264,"出征","gate"],[209,416,"制卡台","forge"],[462,670,"货架  %d/3"%stock.size(),"bag"],[1267,537,"账簿","log"]]:
		var title=emblem[2]
		var pos=Vector2(emblem[0],emblem[1])
		var size=23
		var w=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		draw_string_outline(font,pos+Vector2(-w/2,7),title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,7,Color("160e17"))
		draw_string(font,pos+Vector2(-w/2,7),title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,BONE)
		hit(pos.x-77,pos.y-29,154,58,emblem[3])
	hit(15,32,223,257,"gate")
	hit(20,306,284,313,"forge")
	hit(389,148,150,509,"bag")
	hit(581,215,191,192,"bag")
	hit(75,666,131,127,"help")
	hit(1615,218,185,233,"gate")
	hit(1206,572,122,138,"log")
	var rank=db.s.get("guild",0)
	var target="工坊  ·  已满级"
	if rank<db.rules.guild.size():
		var tier=db.rules.guild[rank]
		target="工坊  ·  "+("售出 %d 张卡"%tier.sales if db.s.sold<tier.sales else ("通关 %d 次"%tier.wins if db.s.wins<tier.wins else tier.name))
	medallion(824,18,260,target,"guild",GOLD)
	medallion(1101,18,216,"金币    "+str(db.s.gold),"log",GOLD)
	medallion(1329,18,145,"仓库  "+str(db.s.cards.size()),"bag",BONE)
	medallion(1486,18,126,"图鉴","book",BONE)
	medallion(1625,18,145,"菜单","help",BONE)
	coin(Vector2(1128,45),0.8)
	var tip="委托  ·  售出%s卡  +%d 金币"%[db.CATS[db.request_type()],int(db.rules.order_bonus)]
	if db.s.bad:tip="下次出征基础属性减半"
	elif db.s.holiday>Time.get_unix_time_from_system():tip="小长假 · 来客减少两成"
	elif db.s.draft:tip="制卡台上有未完成的卡"
	medallion(1404,718,364,tip,"log",BONE)

	hit(1190,520,151,71,"log")
	lantern_art.shop(self,locals[4])
	if not panel:mentor.shop(self)


func rect(x,y,w,h,col):
	draw_rect(Rect2(x,y,w,h),col)
func frame(x,y,w,h,col,border=EDGE):
	rect(x-2,y+4,w+4,h,Color("0a071990"))
	rect(x,y,w,h,INK)
	rect(x+2,y+2,w-4,h-4,border)
	rect(x+4,y+4,w-8,h-8,col)
	rect(x+6,y+5,w-12,2,Color(1,1,1,0.06))
	for v in [Vector2(x+5,y+5),Vector2(x+w-9,y+5),Vector2(x+5,y+h-9),Vector2(x+w-9,y+h-9)]:
		draw_rect(Rect2(v,Vector2(4,4)),border.lightened(0.35))

func label(x,y,w,txt,size=25,col=BONE,align=0,f=null):
	if not f:f=font
	var msg=str(txt)
	while size>14 and f.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w:size-=1
	var width=f.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var a=x+[0,(w-width)*0.5,w-width][align]
	var b=Vector2(round(a),round(y+(f.get_ascent(size)-f.get_descent(size))*0.5))
	draw_string(f,b+Vector2(1,2),msg,HORIZONTAL_ALIGNMENT_LEFT,w,size,Color("100c208e"))
	draw_string(f,b,msg,HORIZONTAL_ALIGNMENT_LEFT,w,size,col)

func paragraph(x,y,w,txt,size=23,col=SOFT,lines=4):
	var line=""
	for ch in txt:
		if font.get_string_size(line+ch,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w:
			label(x,y,w,line,size,col)
			y+=size+7
			lines-=1
			if lines==0:return
			line=""
		line+=ch
	label(x,y,w,line,size,col)

func hit(x,y,w,h,cmd,arg=0):
	hot.append([Rect2(x+offset,y,w,h),cmd,arg])
func shortcut(title,key):
	return title if touch_ui else title+"   ·   "+key

func btn(x,y,w,h,txt,cmd,arg=0,tint=null,size=25):
	var over=Rect2(x+offset,y,w,h).has_point(mouse)
	var r=Rect2(x,y,w,h)
	var accent=GOLD if tint==null else tint
	var fill=Color("311f1a") if tint==null else Color("321e18").lerp(accent,0.19)
	if over:fill=fill.lightened(0.08)
	forge_art._fill(self,r,7,Color("110f14"))
	forge_art._fill(self,r.grow(-3),5,fill)
	forge_art._rim(self,r.grow(-3),5,Color("c69054") if over or tint!=null else Color("805333"),2)
	forge_art._rim(self,r.grow(-7),3,Color("c08b553f"),1.3)
	draw_line(Vector2(x+7,y+4),Vector2(x+w-7,y+4),Color("fbc78d9f"),2)
	for k in [x+9,x+w-9]:
		for j in [y+9,y+h-9]:forge_art._rivet(self,Vector2(k,j),2.4,true)
	label(x+11,y+h/2,w-22,txt,size,BONE if tint==null else accent,1)
	hit(x,y,w,h,cmd,arg)

func star(p,r,col):
	var points=PackedVector2Array()
	for i in 8:points.append(p+Vector2.UP.rotated(i*PI/4)*(r if i%2==0 else r*0.24))
	draw_colored_polygon(points,col)

# Share two small radial masks. Their alpha ramps work at any camera scale.
var halo_mask=radial_mask(false)
var disc_mask=radial_mask(true)

static func radial_mask(solid:bool) -> GradientTexture2D:
	var tex=GradientTexture2D.new()
	tex.width=192
	tex.height=192
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(0.5,0.5)
	tex.fill_to=Vector2(1,0.5)
	var g=Gradient.new()
	g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	if solid:
		g.set_offset(0,0.992)
	else:
		# Preserve the brightest inner ring and soften the old stepped falloff.
		g.add_point(0.045,Color.WHITE)
		g.add_point(0.50,Color(1,1,1,0.58))
	tex.gradient=g
	return tex

func disc(p:Vector2,r:float,col:Color):
	if r>0.0:draw_texture_rect(disc_mask,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),false,col)

func glow(p:Vector2,r:float,col:Color,alpha:float):
	if r<=0 or alpha<=0:return
	# Alpha compositing of twelve layers, each with 1/12th of the light.
	var center=1.0-pow(1.0-alpha/12.0,12)
	draw_texture_rect(halo_mask,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),false,Color(col,center))

func coin(p,s=1.0):
	for i in 3:draw_circle(p+Vector2(0,2-i),s*(13-i*2),[Color("814527"),Color("ffce61"),Color("df852f")][i])
	draw_rect(Rect2(p-Vector2(3,6)*s,Vector2(6,12)*s),Color("fff3a3"))



func world_origin():
	return (Vector2(900,421)-trail.camera*ZOOM+shake).round()

func tone(room):
	return {"start":BONE,"boss":PINK,"fight":VIOLET if room.theme=="mine" else Color("9dc3db"),"cache":GOLD,"shrine":JADE}[room.mode]

var captions=preload("res://art/callouts.gd").new()
var contact=preload("res://art/contact.gd").new()
var skill_art=preload("res://art/skill.gd").new()
var crucible=preload("res://art/crucible.gd").new()
var oracle=preload("res://art/oracle.gd").new()
var altar_art=preload("res://art/seal.gd").new()

func mini_map(a):
	var q=a.run
	var shown=[]
	for i in q.seen:
		if i not in shown:shown.append(i)
		for n in a.atlas.rooms[i].doors.values():
			if n not in shown:shown.append(n)
	var extent=Rect2(a.room.cell,Vector2.ZERO)
	for i in shown:extent=extent.expand(a.atlas.cells[i])
	var unit=82 if map_open else 27
	var center=Vector2(900,376) if map_open else Vector2(1586,100)
	if map_open:
		hot.clear()
		rect(0,0,1800,810,Color("070511b0"))
		forge_art._steel(self,Rect2(493,96,814,609),9)
		label(548,151,704,"第 %d 幕   ·   %s    /    %s"%[a.chapter+1,a.act.title,a.act.boss],31,GOLD,1,serif)
		label(538,621,724,"蓝色：战斗    紫色：矿坑    绿色：泉水    金色：宝箱    红色：首领",20,BONE,1)
		label(545,667,710,"亮框为当前位置，暗色为已清理房间    ·    点任意处继续",19,SOFT,1)
		hit(0,0,1800,810,"map")
	else:
		forge_art._fill(self,Rect2(1489,18,194,165),10,Color("100f1cd6"))
		forge_art._rim(self,Rect2(1489,18,194,165),10,Color("9a7049"),2)
		hit(1489,18,194,165,"map")
	var pts={}
	for i in shown:pts[i]=(center+(a.atlas.cells[i]-extent.get_center())*unit).round()
	for i in shown:
		for j in a.atlas.rooms[i].doors.values():
			if j in shown and j>i:draw_line(pts[i],pts[j],Color("ab9574"),6 if map_open else 3)
	for i in shown:
		var room=a.atlas.rooms[i]
		var color=tone(room)
		var r=Vector2(53,41) if map_open else Vector2(18,14)
		var bounds=Rect2(pts[i]-r/2,r)
		draw_rect(bounds.grow(2),INK)
		draw_rect(bounds,color.darkened(0.68 if i in q.cleared else 0.2))
		draw_rect(bounds,Color.WHITE if i==q.step else color, false,3 if i==q.step else 1)
		if map_open:
			var tag={"boss":"首领","fight":"矿坑" if room.theme=="mine" else "战斗","shrine":"泉水","cache":"宝箱","start":"起点"}[room.mode]
			label(pts[i].x-24,pts[i].y,48,tag,19,BONE,1)
		elif i==q.step:star(pts[i],7,Color.WHITE)
		elif i not in q.seen:rect(pts[i].x-2,pts[i].y-2,4,4,INK)

func incoming(a,cam):
	# Incoming fire stays visible even under a player volley or stacked hits.
	draw_set_transform(cam,0,Vector2.ONE*ZOOM)
	for b in a.shots:
		if b.has("target"):continue
		var tint=Color("ff665c")
		# Anchor the threat and its warning to the same ground point as collision.
		var p=b.p
		var dir=b.v.normalized()
		glow(p,10,tint,0.60)
		draw_line(p-dir*12,p,Color(tint,0.45),2.6)
		disc(p,5.0,Color("361a29"))
		for side in [-1,1]:
			draw_line(p+dir*6,p+dir.orthogonal()*4.8*side,Color("ffb27a"),1.1)
		disc(p,3.5,tint)
	# Stamp every core last, so another projectile's trail cannot cover it.
	for b in a.shots:
		if b.has("v"):disc(b.p,1.8,Color("fff8c6"))
	scope(0)

func fight_view():
	var a=trail
	var q=a.run
	var cam=world_origin()
	draw_set_transform(cam,0,Vector2.ONE*ZOOM)
	var motion=db.s.get("motion",1)
	var rel=a.room
	for x in [55,129,317,391]:
		var pt=Vector2(x,23)
		var light=Color("f99341") if not q.mine else Color("cd73ff")
		glow(pt,52+3*sin(t*4+x),light,0.28)
		glow(pt,28,light,0.28)
		rect(x-5,15,10,13,INK)
		rect(x-4,16,8,10,Color("966145"))
		rect(x-3,17,6,8,light)
		rect(x-2,18,4,6,Color("fff2c0"))
		rect(x-6,14,12,2,GOLD)
		rect(x-5,26,10,2,GOLD)
		for k in 4:
			var at=Vector2(x+sin(x+k+t*2)*4,16-fmod(k*5+t*9,19.0))
			rect(at.x,at.y,1,1,BONE)
	for k in rel.doors:
		var to=a.atlas.rooms[rel.doors[k]]
		portals.gate(self,rel.theme,k,not a.cleared or a.mode=="boss",t,tone(to))
		if a.cleared and a.mode!="boss":
			var p=a.atlas.ENTRY[k]+a.atlas.DIR[k]*33
			glow(p,32,tone(to),0.22)
	if a.mode in ["cache","shrine","start"] and q.step not in q.claimed:
		glow(a.atlas.CENTER,49,GOLD if a.mode=="cache" else JADE,0.35)
		portals.relic(self,a.mode,t)
	for i in 36:
		var pt=Vector2(17+posmod(i*127,413)+sin(t*0.6+i)*8,239-fmod(i*83.4+t*5,185.0))
		var hue=VIOLET if q.mine else GOLD
		glow(pt,5,hue,0.17)
		star(pt,1.1,Color(hue,0.5+sin(t*2+i)*0.45))
	for v in a.sparks:
		draw_rect(Rect2(v.p,Vector2.ONE*(1+v.life*6)),Color(GOLD,minf(1.0,v.life*4)))
	if a.trap:
		var phase=1.0-a.trap.time/a.trap.full
		if a.chapter==1:
			for zone in a.trap.zones:
				var area=zone.intersection(Rect2(16,32,416,208))
				draw_rect(area,Color(0.9,0.18,0.07,0.14+0.24*phase))
				draw_rect(area,Color("ff8950"),false,1.4)
				var bar=zone.size
				if bar.x<bar.y:bar.x*=phase
				else:bar.y*=phase
				draw_rect(Rect2(zone.get_center()-bar/2,bar).intersection(area),Color("ffbf5348"))
				for j in range(1,9):
					var point=area.position+area.size*Vector2(0.5,j/9.0) if area.size.y>area.size.x else area.position+area.size*Vector2(j/9.0,0.5)
					star(point,3+phase*3,GOLD)
		else:
			var point=a.trap.safe
			var r=a.trap.radius
			draw_rect(Rect2(16,32,416,208),Color(0.4,0.03,0.19,0.15+phase*0.25))
			draw_circle(point,r,Color("37cda959"))
			draw_arc(point,r,0,TAU,64,JADE,2)
			draw_arc(point,r+22*(1-phase),0,TAU,64,GOLD,1.5)
			for j in 8:star(point+Vector2.RIGHT.rotated(t+j*TAU/8)*r,4,JADE)
			if a.pos.distance_to(point)>r:
				var dir=a.pos.direction_to(point)
				for signum in [-1,1]:draw_line(a.pos+dir*21,a.pos+dir*12+dir.orthogonal()*signum*5,JADE,2)
	if a.pulse!=null:
		var center=a.pulse.center
		var radius=a.cfg.pulse_radius
		var fill=1-a.pulse.left/a.cfg.pulse_delay
		draw_circle(center,radius,Color(0.79,0.13,0.19,0.08+fill*0.13))
		draw_arc(center,radius,0,TAU,64,PINK,1.3)
		draw_arc(center,radius*fill,0,TAU,64,GOLD,1.2)
		for n in 20:
			var ray=Vector2.RIGHT.rotated(n*TAU/20)
			draw_line(center+ray*(radius-4),center+ray*radius,GOLD,1.6)
	for zone in a.blooms:
		var reach=a.cfg.blossom.radius
		disc(zone.p,reach,Color("f03f612f"))
		draw_arc(zone.p,reach,0,TAU,40,PINK,1)
		draw_arc(zone.p,reach*clampf(zone.time/zone.full,0,1),0,TAU,40,GOLD,1.5)
		for j in 8:star(zone.p+Vector2.RIGHT.rotated(t*2+j*TAU/8)*(reach-7),3,PINK)
	contact.floor_magic(self,a)
	if a.lit<a.lamps.size():contact.lamp(self,a)
	var dust=Color("d0b0f1") if q.mine else Color("b5b698")
	for step in a.footfalls:
		var u=1-step.life/0.36
		for side in [-1,1]:
			var at=step.p-step.dir*5*u+step.dir.orthogonal()*side*(2+u*5)-Vector2(0,7*u)
			var size=(3.0 if step.dash else 1.8)*(1-u*0.75)
			rect(at.x,at.y,size,size,Color(dust,(1-u)*0.52))
	var layers=[]
	var hero_light=light_at(a.pos,rel.theme)
	footprint(a.pos,10,hero_light)
	# Keep boots and silhouette readable when walking behind a tall enemy or pillar.
	var hero_layer=a.pos.y
	for m in a.mobs:
		if m.p.y<a.pos.y:continue
		var boss=m.kind in a.cfg.leaders
		if absf(m.p.x-a.pos.x)<(79 if boss else 32) and m.p.y-a.pos.y<(113 if boss else 49):
			hero_layer=maxf(hero_layer,m.p.y+1)
	for box in rel.boxes:
		if box.grow(14).has_point(a.pos):hero_layer=maxf(hero_layer,box.end.y+1)
	layers.append({"y":hero_layer,"hero":true})
	for box in rel.boxes:layers.append({"y":box.end.y,"box":box})
	for m in a.mobs:
		var lighting=light_at(m.p,rel.theme)
		var fly=m.kind=="bat"
		footprint(m.p,31 if m.kind in a.cfg.leaders else (9 if fly else 12),lighting,fly)
		layers.append({"y":m.p.y,"mob":m,"light":lighting})
		if m.warn>0:
			if m.kind in a.cfg.ranged:
				for angle in a.arcs(m):
					var ray=m.p.direction_to(m.aim).rotated(angle)
					var length=0
					while length<minf(432,m.p.distance_to(m.aim)+36) and a.atlas.accessible(rel,m.p+ray*(length+6),2,false):length+=6
					contact.telegraph(self,m,ray,length,1.0-m.warn/m.get("wind_duration",0.65))
				draw_arc(m.aim,11,0,TAU,24,PINK,1)
			else:
				draw_circle(m.p,37,Color("ff624939"))
				draw_arc(m.p,37,0,TAU,32,PINK,1)
	for echo in a.echoes:
		if motion==0:break
		var fade=echo.life/0.135
		var trail_pos=echo.p-Vector2(0,14)
		for side in [-1,1]:
			var tip=trail_pos+a.direction.orthogonal()*side*7
			draw_line(tip-a.direction*6,tip+a.direction*4,Color(JADE,fade*0.6),1)
			if a.mark=="dash":
				var feather=tip+a.direction.orthogonal()*side*4
				draw_line(feather-a.direction*14,feather,Color(VIOLET,fade),1.5)
				star(feather,3.2,Color(BONE,fade))
		if "capybara" not in a.ids and (motion==2 or echo.life>0.084):
			var rear_ghost=echo.facing.y< -0.59
			draw_set_transform((cam+echo.p*ZOOM).round(),0.16*a.direction.x,Vector2.ONE*1.37)
			folk.actor(self,"hero",echo.age,false,echo.left,0,not rear_ghost and absf(echo.facing.x)>0.55,Color(0.55,1.6,1.7,0.32*fade),rear_ghost,echo.gait)
			draw_set_transform(cam,0,Vector2.ONE*ZOOM)
	layers.sort_custom(func(x,y):return x.y<y.y)
	for entry in layers:
		if entry.has("box"):
			ruins.foreground(self,entry.box)
			continue
		if entry.has("hero"):
			if hero_layer>a.pos.y:
				glow(a.pos-Vector2(0,21),30,Color("081120"),0.92)
				draw_arc(a.pos,11.5,0.25,2.90,18,JADE,1.65)
			if a.ward_flash>0:
				var u=a.ward_flash/0.26
				var center=a.pos-Vector2(0,15)
				var radius=31-10*u
				var hue=GOLD if a.mark=="ward" else JADE
				for j in 6:
					var ray=Vector2.UP.rotated(TAU*j/6)
					var edge=center+ray*radius
					draw_line(edge,center+ray.rotated(TAU/6)*radius,Color(hue,u),1.8)
					star(edge,3.6*u,Color(BONE,u))
			if a.inv>0:draw_arc(a.pos-Vector2(0,15),23,0,TAU,28,JADE,2)
			var look=a.direction if a.dash_time>0 else a.facing
			var rear=look.y< -0.59
			var side=not rear and absf(look.x)>0.55
			if "capybara" in a.ids:beast.actor(self,"capy",a.pos,a.age,a.walking,a.left,maxf(a.slash*5,0),rear,a.gait)
			else:
				var kick=sin(clampf(a.slash/0.18,0,1)*PI)*(-1.7 if a.heavy else -0.95)
				var flow=smoothstep(0,0.05,a.dash_time)
				var lean=0.12*a.direction.x*flow if motion else 0.0
				draw_set_transform((cam+(a.pos+a.cast_dir*kick)*ZOOM).round(),lean,Vector2.ONE*1.37)
				folk.actor(self,"hero",a.age,a.pace>0,(look.x<0 if a.dash_time>0 and absf(look.x)>0.2 else a.left),maxf(a.slash/0.18,0),side,hero_light[0],rear,a.gait,a.ready_cast,a.pace,flow if motion else 0.0)
				draw_set_transform(cam,0,Vector2.ONE*ZOOM)
			if not rear and a.dash_time<=0 and "capybara" not in a.ids and (a.ready_cast>0 or a.slash>0):
				cast_art.hand(self,a.pos-Vector2(0,16),a.facing,a.ready_cast,maxf(0,a.slash/0.18),a.left)
			if a.slash>0:cast_art.release(self,a.pos-Vector2(0,14),a.cast_dir,1.0-a.slash/0.18,a.heavy,false,true)
			continue
		var m=entry.mob
		var clock=m.get("anim",0.0)+m.total*0.07
		var lift=6+sin(clock*5)*1.7 if m.kind=="bat" else 0.0
		var rear=m.get("rear",false)
		var wind=1.0-m.warn/m.get("wind_duration",0.65) if m.warn>0 else 0.0
		var strike=m.get("release",0.0)/0.21
		var dir=m.p.direction_to(m.get("aim",a.pos))
		var hit=a.pos.direction_to(m.p)*sin(PI*clampf(m.flash/0.13,0,1))*1.6
		var shift=dir*(sin(PI*strike)*(1.4 if m.kind in a.cfg.ranged else 4.0)-wind*1.4)+hit
		var skin=m.get("skin",m.kind)
		var z={"crucible":1.05,"oracle":1.04,"stag":1.04,"shroom":0.36,"slime":0.31,"bat":0.34,"wolf":0.39,"mole":0.32,"spider":0.29,"snake":0.39}[m.kind]
		draw_set_transform((cam+(m.p+shift-Vector2(0,lift))*ZOOM).round(),0,Vector2.ONE*ZOOM*z)
		if m.kind in ["crucible","oracle"]:
			var charging=(1.0-a.trap.time/a.trap.full) if a.trap else maxf(wind,strike)
			var painter=crucible if m.kind=="crucible" else oracle
			painter.draw(self,clock,charging,a.enraged,rear)
		else:
			var tone=entry.light[0].lerp(Color("98dbff"),0.56) if m.ice>0 else entry.light[0]
			folk.actor(self,skin,clock,m.get("pace",0)>0,m.get("look_left",m.p.x>a.pos.x),strike,m.get("side",false) and not rear,tone,rear,m.get("gait",0.0),wind,m.get("pace",0.0))
		draw_set_transform(cam,0,Vector2.ONE*ZOOM)
		var center=m.p-Vector2(0,12+lift)
		if wind>0:cast_art.charge(self,center,dir,wind,m.kind in a.cfg.ranged)
		if strike>0:cast_art.release(self,center,dir,1.0-strike,false,true,m.kind in a.cfg.ranged)
		contact.status(self,m,clock,lift)
		entry.z=z
		entry.lift=lift
	for entry in layers:
		if not entry.has("mob"):continue
		var m=entry.mob
		var z=entry.z
		var lift=entry.lift
		if m.flash>0.055:star(m.p-Vector2(0,13),m.flash*85,BONE)
		var p=m.p-Vector2(15,z*100+7+lift)
		p.y=maxf(p.y,34)
		if m.kind not in a.cfg.leaders:
			if m.elite:
				for j in 3:star(p+Vector2(9+j*6,-7 if j==1 else -4),4,GOLD)
			rect(p.x,p.y,30,4,INK)
			rect(p.x+1,p.y+1,28*m.hp/m.total,2,PINK)
		for j in 4:
			if m[["burn","ice","shock","poison"][j]]>0:star(p+Vector2(j*7,-4),4,[PINK,Color("55deff"),GOLD,JADE][j])
	contact.draw(self,a,motion)
	var warning=a.warning()
	contact.danger(self,a,warning)
	for b in a.shots:
		if not b.has("target"):continue
		var p=b.p-Vector2(0,12)
		var echo=b.get("echo",false)
		if echo:
			var start=b.origin-Vector2(0,12)
			draw_line(start,p,Color("b077ff55"),3.0)
			draw_line(start,p,VIOLET,0.85)
			star(start,4,VIOLET)
		skill_art.bolt(self,cam+p*ZOOM,b.p.direction_to(b.target.p).angle(),t,b.strong,echo,b.get("meteor",false))
		draw_set_transform(cam,0,Vector2.ONE*ZOOM)
	scope(0)
	if a.damage_flash>0:
		var alpha=a.damage_flash*2.0
		for j in 6:
			for x in [j*7,1793-j*7]:rect(x,0,7,810,Color(PINK,alpha*(1-j/6.0)))
	captions.reset(a.pos*ZOOM+cam)
	for f in a.fx:
		var boss=a.mode=="boss" and not a.mobs.is_empty()
		var point=f.p*ZOOM+cam-Vector2(0,115+(0.58-f.ttl)*116)
		if boss and f.p.distance_to(a.mobs[0].p)<66:
			point.x+=(-215 if f.has("victim") and a.pos.x>f.p.x else 215)
			point.y-=26
		if f.label.ends_with("金"):point.x+=49
		var size=24 if f.has("n") and f.n>1 else 27
		var width=font.get_string_size(f.label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		var baseline=(captions.place(point,width,boss)+Vector2(-width/2,9)).round()
		draw_string_outline(font,baseline,f.label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,6,Color("180f24eb"))
		draw_string(font,baseline,f.label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,f.color)
	if not practice and a.cleared and a.mode!="boss":
		for k in rel.doors:
			var next=rel.doors[k]
			var node=a.atlas.rooms[next]
			var p=cam+(a.atlas.ENTRY[k]+a.atlas.DIR[k]*50)*ZOOM
			p=p.clamp(Vector2(119,111),Vector2(1681,746))
			if k=="N":p.y=maxf(p.y,122)
			if k=="S":p.y=minf(p.y,679)
			if k=="W" or k=="E":p.y-=58
			if k=="N":p.x+=143
			if p.distance_to(cam+a.pos*ZOOM)<85:continue
			var name=node.title if next not in q.cleared else "返回 · "+node.title
			frame(p.x-98,p.y-22,196,44,Color("1a161df2"),tone(node))
			label(p.x-90,p.y,180,name,20,tone(node),1)
	dial.life(self,q.hp,a.stats.max_hp,q.gold,q.dust)
	frame(44,120,326,39,Color("121322ef"),Color("46838b"))
	label(49,139,92,"盾 %d"%floori(a.ward),20,JADE,1)
	for i in 8:
		rect(144+26*i,134,23,10,Color("323243"))
		rect(144+26*i,134,23*clampf(8*a.ward/a.ward_max-i,0,1),10,JADE)
	if a.recharge>0:rect(144,148,205*(1-a.recharge/a.cfg.regen_delay),2,GOLD)
	var cost_note=a.risk_note()
	if cost_note and not map_open:
		var y=232 if a.lamps else 169
		var edge=clampf(font.get_string_size(cost_note,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+30,325,513)
		var feet=cam+a.pos*ZOOM
		# Leave the feet and aim indicators free at the upper-left doorway.
		if Rect2(43,y,edge,46).grow(56).has_point(feet):y+=115
		frame(43,y,edge,46,INK,PINK)
		label(54,y+22,edge-22,cost_note,20,PINK,1)
	if a.mode=="boss" and a.mobs:
		dial.boss(self,a.mobs[0].hp,a.mobs[0].total,a.enraged,a)
	else:
		var sub="探索 %d / %d"%[q.seen.size(),a.atlas.rooms.size()]
		if a.mobs:sub=("双倍金 · %d" if q.mine else "剩余 %d")%a.mobs.size()
		if a.flash_clear>0:sub="已开门"
		forge_art._fill(self,Rect2(691,19,418,65),10,Color("191421ed"))
		forge_art._rim(self,Rect2(691,19,418,65),10,Color("aa8050"),2)
		label(708,50,217,("夜巡 · " if q.get("night",false) else "")+rel.title,27,BONE,1,serif)
		label(938,50,148,sub,21,GOLD if a.mobs else JADE,1)
	if not practice or a.rehearsing:
		frame(407,26,214,48,Color("151321ef"),EDGE)
		label(412,50,204,("重练  ·  " if a.rehearsing else "")+"第 %d 幕 · %s"%[a.chapter+1,a.act.title],22,GOLD,1)
	if practice:
		btn(1500,20,268,76,"返回手记" if a.rehearsing else "返回制卡台","return_card",0,GOLD,26)
		if not a.rehearsing or not warning:
			frame(1160,20,295,56,INK)
			label(1160,48,295,("重练  ·  %.1f 秒" if a.rehearsing else "试打  ·  %.1f 秒")%a.age,24,JADE,1)
	else:btn(1690,18,88,76,"Ⅱ","pause",0,GOLD,32)
	dial.stick(self,pad if drag>=0 else Vector2(165,658),stick)
	dial.dash(self,maxf(0,a.charge),a.dash_cd)
	if a.mobs:
		var tag=a.style.name
		var active=a.db.imprint(a.db.get_card(a.run.uid))
		if active:tag+=" · "+db.rules.inscriptions[active].name
		if a.chain:tag+=" +%d%%"%roundi(a.chain*a.style.value*100)
		frame(1556,255,188,48,Color("191521ed"),EDGE)
		label(1556,279,188,tag,23,GOLD,1)
		skill_art.draw(self,1.0-a.cooldown/a.fan_time,t)
		hit(1565,341,170,204,"burst")
	hit(1527,552,209,209,"dash")
	for row in [[a.queued_dash,Vector2(1630,652)],[a.queued_fan,Vector2(1650,426)]]:
		if row[0]:draw_arc(row[1],80,0,TAU,48,JADE,5)
	if a.lamps and not a.cleared:
		frame(42,172,327,50,INK,GOLD)
		label(48,197,315,"寻灯  %d / %d   ·   "%[a.lit,a.lamps.size()]+("全部点亮" if a.lit==a.lamps.size() else "靠近金灯"),23,GOLD,1)
	var alarm=""
	var alert_color=GOLD
	if a.mode=="boss" and warning:
		var danger=warning.danger
		var secs=warning.time
		var text={"thorn":"离开荆棘","rose":"避开花雨","crush":"离开熔锤","eclipse":"进入青圈"}[warning.kind] if danger else "已在安全区"
		alarm=text+"   %.1f 秒"%(ceilf(secs*10)*0.1)
		alert_color=PINK if danger else JADE
	var near=a.pos.distance_to(a.atlas.CENTER)<=62
	var hint=""
	if practice and not a.rehearsing:
		var trial_mark=a.db.imprint(a.db.get_card(a.run.uid))
		hint=a.style.name+"  ·  "+a.style.desc
		if trial_mark:
			var actual=db.rules.inscriptions[trial_mark]
			hint=actual.name+"  ·  "+actual.desc
		if mentor.active(db) and a.age<3.5:
			hint="自动普攻   ·   左手移动，右手飞牌和闪避" if touch_ui else "自动普攻   ·   Q 飞牌   ·   移动时按空格冲刺"
	elif loot_timer>0:hint=loot_text
	elif a.mode=="boss" and a.cleared:hint=""
	elif a.mode=="start" and a.age<6:hint="沿发光箭头穿过连廊    ·    右上角可看地图"
	elif a.mode in ["cache","shrine"] and q.step not in q.claimed:
		if not near:hint="靠近房间中央的"+("宝箱" if a.mode=="cache" else "神龛")
		elif a.mode=="cache":btn(705,690,390,82,"开启宝箱 · 选星印","altar",0,GOLD)
		else:
			btn(360,690,340,82,"泉水   恢复 %d%%"%roundi(db.rules.drops.health*100),"reward","heal",JADE)
			btn(728,690,340,82,"星火   攻击 +%d%%"%roundi(db.rules.drops.power*100),"reward","power",GOLD)
			btn(1096,690,340,82,shortcut("寻灯试炼","3"),"vow",0,VIOLET)
	elif a.mode=="fight" and a.run.step in [5,7] and a.mobs and a.age<3.5:hint="金星精英会散射   ·   击败守卫，前往星印宝箱"
	elif warning:
		hint={"rose":"避开地面红圈","thorn":"冲出大圈或在金环合拢时闪避","crush":"离开橙色裂隙","eclipse":"跟随箭头进入青色光圈"}[warning.kind] if warning.danger else "保持在安全区，留意敌弹"
	elif a.enraged and a.chapter>0 and a.mobs.size()>1:
		alarm="援军已到"
		hint="击败首领可直接清场"
	elif a.mode=="fight" and a.mobs and a.age<3.5:hint="飞牌连射   ·   躲入掩体，3 秒未受击后回盾"
	elif a.flash_clear>0:hint="房间已清理    ·    选择出口继续探索"
	if alarm:
		frame(1174,14,298,78,INK,alert_color)
		label(1180,38,286,alarm,25,alert_color,1)
		label(1180,70,286,hint,20,BONE,1)
	elif hint!="" and a.pos.y*ZOOM+cam.y<674:
		frame(607,723,586,56,INK)
		label(627,751,546,hint,21,BONE,1)
	if not practice:mini_map(a)
	if a.shots and not map_open:incoming(a,cam)
	if a.cleared and a.mode=="boss" and not map_open and panel=="":
		hot.clear()
		rect(0,0,1800,810,Color("0b0712b9"))
		forge_art._steel(self,Rect2(332,134,1136,542),15)
		label(375,217,1050,"第 %d 幕   ·   %s 已击败"%[a.chapter+1,a.act.boss],45,GOLD,1,serif)
		if q.get("earned",-1)==a.chapter:
			var reward=a.cfg.pilgrimage.routes[a.chapter]
			label(379,260,1040,"寻灯成功   ·   战利品已含 %d 金和 %d 星砂   ·   账簿有新信"%[reward.gold,reward.dust],22,JADE,1)
		elif a.lamps:label(379,260,1040,"寻灯未完成，本次不加赏",21,SOFT,1)
		var gain=db.payout(q,a.ids,true)
		var loss=db.payout(q,a.ids,false)
		label(375,302,1050,"现在回店    %d 金币    %d 星砂      ·      生命 %d / %d"%[gain.gold,gain.dust,ceili(q.hp),a.stats.max_hp],28,BONE,1)
		if a.chapter+1<a.cfg.chapters.size():
			var next=a.cfg.chapters[a.chapter+1]
			label(375,383,1050,"下一幕   %s    /    %s    ·    过关额外 +%d 金  +%d 星砂"%[next.title,next.boss,next.gold,next.dust],27,JADE,1)
			label(380,452,1040,"保留卡牌与星印，恢复 %d%% 生命。若下一幕立即撤退，仅带回 %d 金币、%d 星砂。"%[roundi(a.cfg.stage_heal*100),loss.gold,loss.dust],23,SOFT,1)
			btn(436,531,418,85,shortcut("胜利回店","1"),"settle","胜利",GOLD)
			btn(919,531,444,85,shortcut("继续深入","E"),"descend",0,JADE)
		else:
			label(375,414,1050,"三幕全部通关   ·   本次共探索 %d 间房，击败 %d 名敌人"%[q.visited+q.seen.size(),q.get("kills",0)],29,JADE,1)
			btn(661,524,478,86,shortcut("领取奖励回店","E"),"settle","胜利",GOLD)
