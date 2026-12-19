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
var db
var trail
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
var face=false
var pad=Vector2.ZERO
var stick=Vector2.ZERO
var drag=-1

var folk=preload("res://art/folk.gd").new()
var beast=preload("res://art/beast.gd").new()
var goods=preload("res://art/goods.gd").new()
var hall=preload("res://art/hall.gd").new()
var hearth=preload("res://art/hearth.gd").new()
var forge_art=preload("res://art/forge.gd").new()
var brass=preload("res://art/brass.gd").new()
var nav=preload("res://art/route.gd").new()
var lane=[]
var back_view=false
var offset=0
var cover_art=preload("res://art/dusk.png")
var locals=[
	{"kind":"guest2","p":Vector2(423,230),"back":false,"face":true,"walk":false},
	{"kind":"guest0","p":Vector2(331,200),"back":false,"face":true,"walk":false},
	{"kind":"guest4","p":Vector2(272,192),"back":true,"face":false,"walk":false},
	{"kind":"guest3","p":Vector2(322,90),"back":false,"face":false,"walk":false},
	{"kind":"guest6","p":Vector2(184,102),"back":true,"face":true,"walk":false},
	{"kind":"guest1","p":Vector2(350,136),"back":false,"face":true,"walk":false},
	{"kind":"guest7","p":Vector2(222,178),"back":true,"face":false,"walk":false}
]

func prepare():
	add_child(scenery)
	scenery.show_behind_parent=true
	scenery.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	scenery.draw.connect(background)

func background():
	if page=="cover":
		var ratio=810.0/cover_art.get_height()
		var w=cover_art.get_width()*ratio
		scenery.draw_texture_rect(cover_art,Rect2((1800-w)/2.0,0,w,810),false)
	elif page=="shop":
		scenery.draw_set_transform(Vector2.ZERO,0,Vector2(3,3))
		hall.base(scenery)
		goods.furniture(scenery)
	else:
		var graph=trail.atlas
		scenery.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		scenery.draw_rect(Rect2(-1800,-1300,3600,2600),Color("100f1c"))
		for i in 480:
			var pos=Vector2(posmod(i*12347,2699)-1300,posmod(i*4777,1943)-900)
			scenery.draw_rect(Rect2(pos,Vector2(3,3)),Color("49415a"))
		for i in graph.rooms.size():
			var node=graph.rooms[i]
			var delta=node.cell-trail.room.cell
			if absf(delta.x)+absf(delta.y)>1:continue
			var start=delta*graph.PITCH*ZOOM
			scenery.draw_set_transform(start,0,Vector2.ONE*ZOOM)
			ruins.room(scenery,node.theme,node.style,node.doors.keys(),node.boxes)
			for k in node.doors:
				if k in ["E","S"] and (i==trail.run.step or node.doors[k]==trail.run.step):
					portals.corridor(scenery,node.theme,k)
			if i!=trail.run.step:scenery.draw_rect(Rect2(0,0,448,256),Color("0e10178c"))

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
	hearth.live(self,t)
	for j in 50:
		rect(0,810-j*3-3,1800,3,Color(0.04,0.02,0.04,0.85*pow(1.0-j/50.0,1.7)))
		rect(0,j*2,1800,2,Color(0.06,0.03,0.07,0.49*pow(1.0-j/50.0,1.5)))
	var msg="卡牌词条重铸大师"
	draw_string_outline(serif,Vector2(57,62),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,42,8,Color("231217ac"))
	draw_string(serif,Vector2(57,62),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,42,BONE)
	star(Vector2(34,47),13,GOLD)
	var a=0.82+sin(t*2.1)*0.17
	var start="点击屏幕进入店铺" if not db.s.run else "点击屏幕继续出征"
	label(619,749,562,start,34,Color(BONE,a),1,serif)
	for side in [-1,1]:
		var p=Vector2(900+side*164,750)
		star(p,11,Color(GOLD,a))
		draw_line(p+Vector2(side*18,0),p+Vector2(133*side,0),Color(GOLD,a),1.4)
	hit(0,0,1800,810,"enter")
	medallion(1630,717,137,"声音"+("关" if db.s.muted else "开"),"mute",BONE)
	medallion(34,717,138,"玩法手册","help",BONE)

func speech(p,txt):
	var w=font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+33
	var x=clampf(p.x+16,15,1785-w)
	var y=p.y-153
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

func shadow(p,r):
	for i in 3:
		draw_rect(Rect2(p-Vector2(r-i*2,i+1),Vector2(2*(r-i*2),2*i+2)),Color("130c174f"))

func store_view():
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*3)
	hall.live(self,t)
	var stock=[]
	for c in db.group("listed"):stock.append(STARS[[3,5,8].find(c.base)])
	goods.stock(self,t,stock)
	var crowd=people.duplicate()
	crowd.append_array(locals)
	crowd.append({"p":hero,"kind":"hero","face":face,"walk":walk,"back":back_view})
	crowd.sort_custom(func(a,b):return a.p.y<b.p.y)
	for a in crowd:shadow(a.p,9)
	for light in [Vector2(129,37),Vector2(204,38),Vector2(536,117),Vector2(566,119),Vector2(39,132),Vector2(43,58)]:
		glow(light,49,Color("ffae49") if light.y!=58 else Color("408bff"),0.21 if light.y!=58 else 0.36)
	for i in range(9):
		var fade=Color(0.09,0.04,0.09,0.026)
		rect(0,0,600,2+i*4,fade)
		rect(0,267-i*5,600,3+i*5,fade)
		rect(0,0,5+i*6,270,fade)
		rect(595-i*6,0,5+i*6,270,fade)
	for a in crowd:
		var z=1.91 if a.kind=="hero" else 1.69
		var p=(a.p*3).round()
		draw_set_transform(p,0,Vector2.ONE*z)
		folk.actor(self,a.kind,Vector2.ZERO,t+float(a.kind.hash()%100)*0.1,a.walk,a.face,0,a.get("back",false))
	scope(0)
	var first=db.s.next==1
	if (first or t<18.0) and fmod(t,15.0)<9.0:
		speech(locals[2].p*3-Vector2(50,0),"最近怎么样？")
		speech(locals[1].p*3,"还好。")
	if (people.is_empty() or people[0].p.x>248) and fmod(t,10)<6:
		speech(locals[4].p*3,"有新卡吗？" if not stock else "让我瞧瞧…")
	for a in people:
		if a.line!="" and a.p.x<490 and a.p.y>66 and (a.p.x<223 or a.p.x>386 or a.stage==1):speech(a.p*3,a.line)
	star(hero*3-Vector2(0,123+sin(t*4)*4),10,Color("fff2b3"))
	for emblem in [[139,264,"出征","gate"],[209,416,"制卡台","forge"],[462,670,"货架  %d/3"%stock.size(),"bag"],[1267,568,"账簿","log"]]:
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

func glow(p,r,col,alpha):
	for i in range(12,0,-1):draw_circle(p,r*i/12.0,Color(col,alpha/12.0))

func coin(p,s=1.0):
	for i in 3:draw_circle(p+Vector2(0,2-i),s*(13-i*2),[Color("814527"),Color("ffce61"),Color("df852f")][i])
	draw_rect(Rect2(p-Vector2(3,6)*s,Vector2(6,12)*s),Color("fff3a3"))



func world_origin():
	return (Vector2(900,421)-trail.camera*ZOOM+shake).round()

func tone(room):
	return {"start":BONE,"boss":PINK,"fight":VIOLET if room.theme=="mine" else Color("9dc3db"),"cache":GOLD,"shrine":JADE}[room.mode]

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
		label(548,151,704,"星灯遗迹    ·    探索地图",31,GOLD,1,serif)
		label(538,621,724,"蓝色：战斗    紫色：矿坑    绿色：泉水    金色：宝箱    红色：鹿王",20,BONE,1)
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
			var tag={"boss":"鹿王","fight":"矿坑" if room.theme=="mine" else "战斗","shrine":"泉水","cache":"宝箱","start":"起点"}[room.mode]
			label(pts[i].x-24,pts[i].y,48,tag,19,BONE,1)
		elif i==q.step:star(pts[i],7,Color.WHITE)
		elif i not in q.seen:rect(pts[i].x-2,pts[i].y-2,4,4,INK)

func fight_view():
	var a=trail
	var q=a.run
	var cam=world_origin()
	draw_set_transform(cam,0,Vector2.ONE*ZOOM)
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
	for zone in a.blooms:
		draw_circle(zone.p,34,Color("f03f612f"))
		draw_arc(zone.p,34,0,TAU,40,PINK,1)
		draw_arc(zone.p,34*clampf(zone.time/1.46,0,1),0,TAU,40,GOLD,1.5)
		for j in 8:star(zone.p+Vector2.RIGHT.rotated(t*2+j*TAU/8)*27,3,PINK)
	for m in a.mobs:
		shadow(m.p,18 if m.kind=="stag" else 12)
		if m.warn>0:
			if m.kind in a.cfg.ranged:
				draw_line(m.p-Vector2(0,10),m.aim-Vector2(0,10),Color("ff755daa"),1.3)
				draw_arc(m.aim,11,0,TAU,24,PINK,1)
			else:
				draw_circle(m.p,37,Color("ff624939"))
				draw_arc(m.p,37,0,TAU,32,PINK,1)
		var z=0.85 if m.kind=="stag" else 0.71
		draw_set_transform((cam+m.p*ZOOM).round(),0,Vector2.ONE*ZOOM*z)
		beast.actor(self,m.kind,Vector2.ZERO,t,m.moving,m.p.x>a.pos.x,m.warn*1.7)
		draw_set_transform(cam,0,Vector2.ONE*ZOOM)
		if m.flash>0:
			star(m.p-Vector2(0,13),m.flash*105,BONE)
			for i in 8:
				var ray=Vector2.RIGHT.rotated(i*0.785+0.3)
				var at=m.p-Vector2(0,13)+ray*(28-140*m.flash)
				draw_line(at,at+ray*45*m.flash,GOLD if i%2 else JADE,1.5)
		var p=m.p-Vector2(15,101 if m.kind=="stag" else 36)
		p.y=maxf(p.y,34)
		if m.kind!="stag":
			rect(p.x,p.y,30,4,INK)
			rect(p.x+1,p.y+1,28*m.hp/m.total,2,PINK)
		for j in 4:
			if m[["burn","ice","shock","poison"][j]]>0:star(p+Vector2(j*7,-4),4,[PINK,Color("55deff"),GOLD,JADE][j])
	if a.dash_time>0:
		for i in 6:
			var pt=a.pos-Vector2(0,14)-a.direction*i*9
			draw_circle(pt,12-i,Color(JADE,0.36-0.05*i))
	shadow(a.pos,13)
	if a.inv>0:draw_arc(a.pos-Vector2(0,15),23,0,TAU,28,JADE,2)
	if "capybara" in a.ids:beast.actor(self,"capy",a.pos,t,a.moving,a.left,maxf(a.slash*5,0))
	else:
		draw_set_transform((cam+a.pos*ZOOM).round(),0,Vector2.ONE*1.94)
		folk.actor(self,"hero",Vector2.ZERO,t,a.moving,a.left,maxf(a.slash*5,0),a.moving and a.direction.y< -0.6 and a.slash<=0)
		draw_set_transform(cam,0,Vector2.ONE*ZOOM)
	if a.slash>0:draw_arc(a.pos-Vector2(0,15),21,(PI if a.left else 0)-0.85,(PI if a.left else 0)+0.85,16,GOLD,2)
	for b in a.shots:
		var good=b.has("target")
		var p=b.p-Vector2(0,12)
		var tint=JADE if good else Color("ff665c")
		var dir=b.p.direction_to(b.target.p) if good else b.v.normalized()
		glow(p,10,tint,0.60)
		draw_line(p-dir*12,p,Color(tint,0.45),2.6)
		draw_circle(p,4.2,Color("361a29"))
		draw_circle(p,3.5,tint)
		draw_circle(p,1.8,Color("fff8c6"))
	scope(0)
	for f in a.fx:
		var rise=141 if a.mode=="boss" and not a.mobs.is_empty() and f.p==a.mobs[0].p else 115
		var pt=f.p*ZOOM+cam-Vector2(76,rise+(0.58-f.ttl)*116)
		if a.mode=="boss" and not a.mobs.is_empty() and f.p.distance_to(a.mobs[0].p)<40:
			pt.x+=166
		if f.label.ends_with("金"):pt.x+=49
		label(pt.x,maxf(pt.y,107),152,f.label,29,f.color,1)
	if a.cleared and a.mode!="boss":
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
	if a.mode=="boss" and a.mobs:
		dial.boss(self,a.mobs[0].hp,a.mobs[0].total,a.enraged)
	else:
		var sub="探索 %d / %d"%[q.seen.size(),a.atlas.rooms.size()]
		if a.mobs:sub=("双倍金 · %d" if q.mine else "剩余 %d")%a.mobs.size()
		if a.flash_clear>0:sub="已开门"
		forge_art._fill(self,Rect2(691,19,418,65),10,Color("191421ed"))
		forge_art._rim(self,Rect2(691,19,418,65),10,Color("aa8050"),2)
		label(708,50,217,rel.title,27,BONE,1,serif)
		label(938,50,148,sub,21,GOLD if a.mobs else JADE,1)
	btn(1690,18,88,76,"Ⅱ","pause",0,GOLD,32)
	dial.stick(self,pad if drag>=0 else Vector2(165,658),stick)
	dial.dash(self,maxf(0,a.charge),a.cfg.dash)
	hit(1527,552,209,209,"dash")
	var near=a.pos.distance_to(a.atlas.CENTER)<=62
	var hint=""
	if loot_timer>0:hint=loot_text
	elif a.mode=="boss" and a.cleared:btn(710,688,380,80,"结算回店","settle","胜利",GOLD)
	elif a.mode=="start" and a.age<6:hint="沿发光箭头穿过连廊    ·    右上角可看地图"
	elif a.mode in ["cache","shrine"] and q.step not in q.claimed:
		if not near:hint="靠近房间中央的"+("宝箱" if a.mode=="cache" else "神龛")
		elif a.mode=="cache":btn(705,690,390,82,"开启宝箱","reward","cache",GOLD)
		else:
			btn(510,690,365,82,"泉水   恢复 %d%%"%roundi(db.rules.drops.health*100),"reward","heal",JADE)
			btn(925,690,365,82,"星火   攻击 +%d%%"%roundi(db.rules.drops.power*100),"reward","power",GOLD)
	elif a.enraged:hint="花雨将至，避开地面红圈"
	elif a.mode=="fight" and a.mobs and a.age<3.5:hint="掩体可挡弹    ·    自动攻击视野内的敌人"
	elif a.flash_clear>0:hint="房间已清理    ·    选择出口继续探索"
	if hint!="" and a.pos.y*ZOOM+cam.y<674:
		frame(607,723,586,56,INK)
		label(627,751,546,hint,21,BONE,1)
	mini_map(a)
