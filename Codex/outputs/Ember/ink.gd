extends Node2D

const GOLD=Color("f5c579")
const BONE=Color("fff0cb")
const SOFT=Color("bdb4ba")
const JADE=Color("76e6cd")
const PINK=Color("ff9388")
const VIOLET=Color("c5a3ff")
const INK=Color("171426")
const EDGE=Color("876047")
const PANEL=Color("262035")
const HUE={"positive":JADE,"negative":PINK,"chaos":VIOLET}
const STARS=[JADE,GOLD,VIOLET]
var font=preload("res://type/Body.otf")
var serif=preload("res://type/Title.ttf")
var hot=[]
var mouse=Vector2(-10,-10)
var t=0.0
var actors=preload("res://art/actors.gd").new()
var shop=preload("res://art/shop.gd").new()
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
var hero=Vector2(187,193)
var walk=false
var face=false
var pad=Vector2.ZERO
var stick=Vector2.ZERO
var drag=-1

func prepare():
	add_child(scenery)
	scenery.show_behind_parent=true
	scenery.draw.connect(background)

func background():
	scenery.draw_set_transform(Vector2.ZERO,0,Vector2(3,3))
	if page=="cover":sky()
	elif page=="shop":shop.base(scenery)
	else:grove.base(scenery,trail.run.mine,trail.run.seed+trail.run.step,trail.boxes)

func sky():
	var r=RandomNumberGenerator.new()
	r.seed=6203
	for y in 270:
		var color=Color("141330").lerp(Color("694776"),clampf(y/120.0,0,1))
		if y>120:color=Color("694776").lerp(Color("f4946c"),clampf((y-120)/68.0,0,1))
		scenery.draw_rect(Rect2(0,y,480,1),color)
	for i in 370:
		var x=r.randi_range(0,480)
		var y=r.randi_range(0,153)
		scenery.draw_rect(Rect2(x,y,1,1),Color(BONE,r.randf_range(0.12,0.93)))
	for i in 160:
		var x=r.randi_range(0,480)
		var y=r.randi_range(110,198)
		scenery.draw_rect(Rect2(x,y,r.randi_range(6,75),r.randi_range(1,4)),Color("f3a47c25"))
	for j in 4:
		var col=[Color("80516a"),Color("502f55"),Color("302445"),Color("17182f")][j]
		for x in range(0,480,2):
			var y=int(181+j*19+sin(x*0.043+j)*13+cos(x*0.073)*6+sin(x*0.012)*14)-r.randi_range(0,4)
			scenery.draw_rect(Rect2(x,y,2,275-y),col)
			if j>=1 and r.randf()<0.45:
				var h=r.randi_range(3,9+j*5)
				for k in h:
					var w=int(k*0.22*(0.65+0.35*sin(k)))+1
					scenery.draw_rect(Rect2(x-w,y+k-h+2,2*w,1),col)
	for j in 24:
		var x=r.randi_range(0,479)
		var h=r.randi_range(30,64)+int(pow(absf(x-240.0)/240.0,6)*85)
		for k in h:
			var w=int(k*0.27*(0.67+0.33*sin(k*0.54)))+r.randi_range(0,2)
			scenery.draw_rect(Rect2(x-w,270-h+k,w*2+1,1),Color("101124"))
	scenery.draw_rect(Rect2(0,0,480,270),Color("100e2329"))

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
	hot.append([Rect2(x,y,w,h),cmd,arg])
func btn(x,y,w,h,txt,cmd,arg=0,tint=null,size=25):
	var over=Rect2(x,y,w,h).has_point(mouse)
	var c=Color("383044") if tint==null else tint
	var fg=BONE if tint==null else INK
	if over:c=c.lightened(0.14)
	frame(x,y,w,h,c,GOLD if over else (EDGE if tint==null else tint.lightened(0.23)))
	label(x+9,y+h/2,w-18,txt,size,fg,1)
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

func card(center,scale_by,k,angle=0.0,kind="",count=0):
	var hue=STARS[k]
	draw_set_transform(center,angle,Vector2.ONE*scale_by)
	frame(-122,-172,244,344,Color("211b35"),GOLD)
	var skycol=[Color("216066"),Color("8e493f"),Color("584685")][k]
	for i in 75:
		rect(-109,-158+i*4,218,4,skycol.lerp(Color("171628"),absf(i-31.0)/46))
	for j in 2:
		draw_rect(Rect2(-110+j*6,-159+j*6,220-j*12,318-j*12),Color(GOLD,0.6-j*0.23),false,2)
	for signx in [-1,1]:
		for signy in [-1,1]:
			var v=Vector2(91*signx,139*signy)
			star(v,13,GOLD)
			draw_line(v-Vector2(0,signy*13),v-Vector2(0,signy*47),GOLD,2)
			draw_line(v-Vector2(signx*13,0),v-Vector2(signx*49,0),GOLD,2)
	glow(Vector2(0,-7),104,hue,0.5)
	for i in [88,80,56]:draw_arc(Vector2(0,-7),i,0,TAU,64,Color(GOLD,0.72),2)
	for i in 24:
		var a=Vector2.UP.rotated(i*PI/12+t*0.12)
		draw_line(a*80-Vector2(0,7),a*(92 if i%3==0 else 85)-Vector2(0,7),GOLD,2)
	for i in 14:star(Vector2(cos(i*6.8)*71,sin(i*4.7)*112),3+(i%3),BONE)
	star(Vector2(0,-125),17,GOLD)
	if kind=="":
		for i in 2:
			var a=PI*i/4
			var points=PackedVector2Array()
			for j in 5:points.append(Vector2(0,-7)+Vector2.UP.rotated(a+j*PI/2)*55)
			draw_polyline(points,BONE,3)
		star(Vector2(0,-7),44,hue)
		star(Vector2(0,-7),20,BONE)
	else:
		var z=2.38 if kind=="stag" else (3.6 if kind=="hero" else 4.6)
		draw_set_transform(center,angle,Vector2.ONE*scale_by*z)
		actors.actor(self,kind,Vector2(0,31 if kind=="stag" else (20 if kind=="hero" else 11)),t,false,false,0)
		draw_set_transform(center,angle,Vector2.ONE*scale_by)
	for j in count:
		var x=(j-(count-1)*0.5)*minf(22,160.0/count)
		star(Vector2(x,116),7,hue)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func cover():
	var center=Vector2(1015,357)
	glow(center,433,Color("ffc481"),0.4)
	for i in [347,338,286]:
		draw_arc(center,i,0,TAU,160,Color(GOLD,0.43),2)
	for i in 40:
		var a=Vector2.UP.rotated(i*TAU/40+t*0.04)
		star(center+a*338,10 if i%5==0 else 4,GOLD)
	card(Vector2(848,390+sin(t)*11),1.04,0,-0.31,"slime",3)
	card(Vector2(1206,377+cos(t)*8),1.06,2,0.27,"stag",8)
	card(Vector2(1022,337+sin(t+1)*11),1.34,1,-0.035,"hero",5)
	for i in 72:
		var v=Vector2(fmod(i*337.3,1440.0)+12*cos(i+t),810-fmod(i*75.3+t*(9+i%19),810.0))
		star(v,2+i%5,Color(BONE,0.45+sin(t+i)*0.34))
	label(91,178,565,"✦    卡 牌 词 条 重 铸 大 师    ✦",25,GOLD,1)
	label(45,298,650,"星灯制卡屋",110,Color("522539"),1,serif)
	label(43,290,650,"星灯制卡屋",110,BONE,1,serif)
	label(75,409,589,"一张好牌，留给客人，还是带去冒险？",28,BONE,1)
	btn(174,511,390,83,("继续出征" if db.s.run else ("推门营业" if db.s.rev==0 else "回到店铺"))+"   ›","enter",0,GOLD,33)
	btn(223,620,292,65,"玩法手册","help")
	label(45,767,420,"星灯制卡屋   /   试玩版  0.4",21,SOFT)
	btn(1246,731,150,58,"音乐  "+("关" if db.s.muted else "开"),"mute")

func shadow(p,r):
	for i in 3:
		draw_rect(Rect2(p-Vector2(r-i*3,i+1),Vector2(2*(r-i*3),2*i+2)),Color("100b2360"))

func money():
	frame(971,18,190,62,INK)
	coin(Vector2(1005,48))
	label(1032,48,116,db.s.gold,28,GOLD)
	frame(1170,18,123,62,INK)
	star(Vector2(1202,49),17,VIOLET)
	label(1229,48,58,db.s.dust,27,VIOLET)

func store_view():
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*3)
	var stock=[]
	for c in db.group("listed"):stock.append(STARS[[3,5,8].find(c.base)])
	for p in [Vector2(151,67),Vector2(371,67),Vector2(119,113)]:
		glow(p,39+sin(t*4)*2,Color("ff9c3e"),0.47)
	for x in [111,333]:
		glow(Vector2(x,59),46,Color("419fda"),0.24)
		draw_colored_polygon(PackedVector2Array([Vector2(x-16,68),Vector2(x+16,68),Vector2(x-31,174),Vector2(x-84,174)]),Color("94cbff0b"))
	glow(Vector2(79,111),49,JADE,0.31)
	glow(Vector2(400,110),54,VIOLET,0.48)
	for i in 43:
		var pt=Vector2(15+fmod(i*64.13,448.0)+4*sin(t+i),225-fmod(i*13.6+t*(1.5+i%5),165.0))
		var intensity=0.35+sin(t*1.6+i)*0.28
		rect(round(pt.x),round(pt.y),1,1,Color(GOLD,intensity))
	shop.paint(self,t,stock)
	var crowd=people.duplicate()
	crowd.append({"p":hero,"kind":"hero","face":face,"walk":walk})
	crowd.sort_custom(func(a,b):return a.p.y<b.p.y)
	for a in crowd:
		shadow(a.p,13)
		actors.actor(self,a.kind,a.p,t,a.walk,a.face,0)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for a in people:
		if a.line!="" and a.p.y<218:
			var x=a.p.x*3-100
			var y=a.p.y*3-185
			frame(x,y,200,50,INK)
			label(x+7,y+25,186,a.line,21,BONE,1)
	frame(22,17,334,65,INK)
	star(Vector2(56,49),19,GOLD)
	label(88,49,250,"星灯制卡屋",31,BONE,0,serif)
	money()
	btn(1305,18,111,62,"菜单","help")
	frame(445,18,472,62,INK)
	label(459,49,444,"委托   ·   售出%s卡    额外 +%d 金币"%[db.CATS[db.request_type()],int(db.rules.order_bonus)],24,GOLD,1)
	var names=["制卡台","货架  %d / 3"%stock.size(),"出征"]
	for i in 3:
		var x=[237,718,1200][i]
		var y=[210,118,139][i]
		var w=[172,210,154][i]
		var cmd=["forge","bag","gate"][i]
		hit(x-136,y,272,257,cmd)
		btn(x-w/2,y,w,58,names[i],cmd,0,[JADE,null,VIOLET][i],26)
		star(Vector2(x,y+68+sin(t*3+i)*4),8,BONE)
	star(hero*3-Vector2(0,148+sin(t*4)*4),11,GOLD)
	var s=db.s
	var tip="点制卡台，选一张卡胚" if s.next==1 else ("制卡台上还有一张未封印的卡" if s.draft else ("在仓库里上架或装备你的卡" if db.group("bag") else ("已装备卡牌，点出征进入林地" if db.group("worn") else ("顾客正在挑选商品" if stock else "点制卡台，制作下一张卡"))))
	if s.bad:tip="相亲欠账 · 下次出征基础属性减半"
	elif s.holiday>Time.get_unix_time_from_system():tip="小长假 · 来客减少 20%"
	frame(24,714,532,72,INK)
	star(Vector2(62,750),14,GOLD)
	label(94,750,444,tip,25)
	btn(811,714,158,72,"账簿","log")
	btn(980,714,158,72,"图鉴","book")
	btn(1149,714,264,72,"仓库  ·  %d 张"%s.cards.size(),"bag",0,GOLD,27)

func fight_view():
	var a=trail
	var q=a.run
	draw_set_transform(shake,0,Vector2.ONE*3)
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
			if m.kind in ["shroom","bat","stag"]:
				draw_line(m.p,m.aim,Color("ff755daa"),2)
				draw_arc(m.aim,11,0,TAU,24,PINK,1)
			else:
				draw_circle(m.p,37,Color("ff624939"))
				draw_arc(m.p,37,0,TAU,32,PINK,1)
		actors.actor(self,m.kind,m.p,t,m.moving,m.p.x>a.pos.x,m.warn*1.7)
		if m.flash>0:
			star(m.p-Vector2(0,13),m.flash*105,BONE)
			for i in 8:
				var ray=Vector2.RIGHT.rotated(i*0.785+0.3)
				var at=m.p-Vector2(0,13)+ray*(28-140*m.flash)
				draw_line(at,at+ray*45*m.flash,GOLD if i%2 else JADE,1.5)
		var p=m.p-Vector2(15,76 if m.kind=="stag" else 35)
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
	actors.actor(self,"capy" if "capybara" in a.ids else "hero",a.pos,t,a.moving,a.left,maxf(a.slash*5,0))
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
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for f in a.fx:
		var p=f.p*3-Vector2(77,95+(0.58-f.ttl)*135)
		p.y=maxf(p.y,166)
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

