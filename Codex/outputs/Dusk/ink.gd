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


var grove=preload("res://art/grove.gd").new()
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
		scenery.draw_set_transform(Vector2(180,0),0,Vector2(3,3))
		grove.base(scenery,trail.run.mine,trail.run.seed+trail.run.step,trail.boxes)
		for x in [-60,480]:
			scenery.draw_rect(Rect2(x,0,60,270),Color("15171c"))
			for j in 12:
				var y=j*24
				scenery.draw_rect(Rect2(x+1,y+1,58,22),Color("24242c"))
				scenery.draw_rect(Rect2(x+4,y+3,52,2),Color("4f4640"))
				for k in [6,52]:scenery.draw_rect(Rect2(x+k,y+9,2,3),Color("a88251"))
			for k in [1,56]:scenery.draw_rect(Rect2(x+k,0,2,270),Color("745034"))
			scenery.draw_rect(Rect2(x+11,0,38,242),Color("201929"))
			scenery.draw_rect(Rect2(x+13,0,34,241),Color("4e2632"))
			scenery.draw_rect(Rect2(x+15,0,30,240),Color("321d2b"))
			for y in [37,133,220]:
				var p=Vector2(x+30,y)
				scenery.draw_polyline(PackedVector2Array([p+Vector2.UP*18,p+Vector2.RIGHT*11,p+Vector2.DOWN*18,p+Vector2.LEFT*11,p+Vector2.UP*18]),Color("aa7744"),1)
				scenery.draw_line(p+Vector2.UP*10,p+Vector2.DOWN*10,GOLD,1)
				scenery.draw_line(p+Vector2.LEFT*6,p+Vector2.RIGHT*6,GOLD,1)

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



func fight_view():
	var a=trail
	var q=a.run
	draw_set_transform(shake+Vector2(180,0),0,Vector2.ONE*3)
	grove.paint(self,q.mine,t,a.mobs.is_empty())
	for i in 6:
		var shaft=Vector2(55+i*83+sin(t/3+i)*8,31)
		var tint=Color("b188ff0b") if q.mine else Color("cbffb90a")
		draw_colored_polygon(PackedVector2Array([shaft,shaft+Vector2(15,0),shaft+Vector2(-28,135),shaft+Vector2(-74,135)]),tint)
	for i in 24:
		var pt=Vector2(33+posmod(i*127,414)+sin(t*0.6+i)*8,239-fmod(i*83.4+t*5,185.0))
		var hue=VIOLET if q.mine else GOLD
		glow(pt,6,hue,0.24)
		star(pt,1.4,Color(hue,0.5+sin(t*2+i)*0.45))
	for zone in a.blooms:
		draw_circle(zone.p,34,Color("f03f612f"))
		draw_arc(zone.p,34,0,TAU,40,PINK,1)
		draw_arc(zone.p,34*clampf(zone.time/1.46,0,1),0,TAU,40,GOLD,1.5)
		for j in 8:star(zone.p+Vector2.RIGHT.rotated(t*2+j*TAU/8)*27,3,PINK)
	for m in a.mobs:
		shadow(m.p,18 if m.kind=="stag" else 12)
		if m.warn>0:
			if m.kind in ["shroom","bat","stag","snake"]:
				draw_line(m.p,m.aim,Color("ff755daa"),2)
				draw_arc(m.aim,11,0,TAU,24,PINK,1)
			else:
				draw_circle(m.p,37,Color("ff624939"))
				draw_arc(m.p,37,0,TAU,32,PINK,1)
		beast.actor(self,m.kind,m.p,t,m.moving,m.p.x>a.pos.x,m.warn*1.7)
		if m.flash>0:
			star(m.p-Vector2(0,13),m.flash*105,BONE)
			for i in 8:
				var ray=Vector2.RIGHT.rotated(i*0.785+0.3)
				var at=m.p-Vector2(0,13)+ray*(28-140*m.flash)
				draw_line(at,at+ray*45*m.flash,GOLD if i%2 else JADE,1.5)
		var p=m.p-Vector2(15,101 if m.kind=="stag" else 47)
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
		draw_set_transform(shake+Vector2(180,0)+a.pos*3,0,Vector2.ONE*2.48)
		folk.actor(self,"hero",Vector2.ZERO,t,a.moving,a.left,maxf(a.slash*5,0),a.moving and a.direction.y< -0.6 and a.slash<=0)
		draw_set_transform(shake+Vector2(180,0),0,Vector2.ONE*3)
	if a.slash>0:draw_arc(a.pos-Vector2(0,15),21,(PI if a.left else 0)-0.85,(PI if a.left else 0)+0.85,16,GOLD,2)
	for b in a.shots:
		var good=b.has("target")
		var p=b.p-Vector2(0,12)
		draw_circle(p,7,Color(JADE if good else PINK,0.28))
		draw_circle(p,4,JADE if good else PINK)
		star(p,3,Color.WHITE)
	if a.mode=="cache":
		frame(215,115,50,31,Color("ad5536"),GOLD)
		rect(216,124,48,4,GOLD)
		star(Vector2(240,128),12,BONE)
	scope(180)
	for f in a.fx:
		var p=f.p*3-Vector2(77,(264 if a.mode=="boss" and f.p.y<160 else 95)+(0.58-f.ttl)*135)
		p.y=maxf(p.y,106)
		label(p.x,p.y,154,f.label,32,f.color,1)
	frame(18,16,397,68,INK)
	rect(40,42,195,15,Color("5f3850"))
	rect(40,42,195*clampf(float(q.hp)/a.stats.max_hp,0,1),15,PINK)
	label(248,49,147,"%d / %d"%[ceili(q.hp),a.stats.max_hp],25,BONE,1)
	var area=["星门驿站","苔光林地","琥珀矿坑" if q.mine else "月影小径","旅人的宝箱","鹿王庭院"][q.step]
	frame(505,16,430,68,INK)
	if a.mode!="boss" or a.mobs.is_empty():label(521,49,398,"%02d / 05     %s"%[q.step+1,area],27,BONE,1)
	frame(1020,16,255,68,INK)
	coin(Vector2(1056,49))
	label(1080,49,83,q.gold,24,GOLD)
	star(Vector2(1176,48),16,VIOLET)
	label(1206,49,62,q.dust,24,VIOLET)
	btn(1287,16,134,68,"暂停","pause")
	for m in a.mobs:
		if m.kind=="stag":
			label(521,49,88,"花雨" if a.enraged else "鹿王",24,PINK if a.enraged else GOLD)
			rect(612,42,296,15,Color("643045"))
			rect(612,42,296*clampf(m.hp/m.total,0,1),15,PINK)
	var origin=pad if drag>=0 else Vector2(161,639)
	draw_circle(origin,89,Color("100d214f"))
	draw_arc(origin,87,0,TAU,56,Color("fff4da7f"),3)
	draw_circle(origin+stick*57,34,Color("fff3d198"))
	var b=Vector2(1290,645)
	draw_circle(b,79,INK)
	draw_circle(b,74,Color("504064"))
	draw_arc(b,74,-PI/2,TAU*(1-clampf(a.charge/1.65,0,1))-PI/2,64,JADE,5)
	label(1215,645,150,"闪避" if a.charge<=0 else "%.1f"%a.charge,30,JADE,1)
	hit(1195,552,192,200,"dash")
	if a.mobs.is_empty():
		if a.mode=="start":
			frame(373,243,694,100,INK,GOLD)
			label(394,274,652,"已装备  ·  "+db.get_card(q.uid).title,27,GOLD,1)
			label(396,311,648,"自动攻击，拖动走位。红色预警出现时闪避。",22,BONE,1)
		if a.mode=="cache":
			frame(487,467,466,63,INK)
			label(499,498,442,"宝箱   +%d 金币   +2 星砂   ·   再选一项"%int(db.rules.drops.cache),22,GOLD,1)
		match a.mode:
			"start":btn(531,688,378,78,"踏入苔光林地   ›","next",0,JADE)
			"cache":
				btn(349,688,350,78,"泉水  ·  恢复 50%","next",2,JADE)
				btn(719,688,350,78,"星火  ·  攻击 +50%","next",3,GOLD)
			"boss":btn(531,688,378,78,"结算回店","settle","胜利",GOLD)
			_:
				if q.step==1:
					btn(349,688,350,78,"月影小径","next",0,JADE)
					btn(719,688,350,78,"矿坑  ·  双倍掉金","next",1,GOLD)
				else:btn(531,688,378,78,"前往下一间   ›","next",0,JADE)
	else:
		var hint="自动攻击   ·   拖动移动，空格闪避"
		if a.rage>0:hint="报复 · 攻击和攻速翻倍"
		if a.enraged:hint="鹿王召唤花雨，躲开预警圈"
		if a.suppress>0:hint="压制 · 攻击和攻速加成减半"
		if a.wound>0:hint="创伤 · 受到伤害增加 25%"
		frame(454,729,532,58,INK)
		label(468,758,504,hint,23,BONE,1)

