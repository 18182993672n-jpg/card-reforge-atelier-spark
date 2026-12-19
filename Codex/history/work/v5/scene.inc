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
	{"kind":"guest0","p":Vector2(316,201),"back":false,"face":true,"walk":false},
	{"kind":"guest4","p":Vector2(290,195),"back":true,"face":false,"walk":false},
	{"kind":"guest3","p":Vector2(322,84),"back":false,"face":false,"walk":false},
	{"kind":"guest6","p":Vector2(183,95),"back":true,"face":true,"walk":false},
	{"kind":"guest1","p":Vector2(352,142),"back":false,"face":true,"walk":false},
	{"kind":"guest7","p":Vector2(228,193),"back":true,"face":false,"walk":false}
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
	draw_colored_polygon(points,Color("5c3424") if hover else Color("221819e9"))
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
	var y=p.y-149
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
	for a in crowd:
		var z=1.92 if a.kind=="hero" else 1.64
		var p=(a.p*3).round()
		draw_set_transform(p,0,Vector2.ONE*z)
		folk.actor(self,a.kind,Vector2.ZERO,t+float(a.kind.hash()%100)*0.1,a.walk,a.face,0,a.get("back",false))
	scope(0)
	var first=db.s.next==1
	if first or t<18.0:
		speech(locals[2].p*3,"最近怎么样？")
		speech(locals[1].p*3,"还好。")
	if people.is_empty() or people[0].p.x>248:
		speech(locals[4].p*3,"有新卡吗？" if not stock else "让我瞧瞧…")
	for a in people:
		if a.line!="" and a.p.x<520 and a.p.y>65:speech(a.p*3,a.line)
	star(hero*3-Vector2(0,123+sin(t*4)*4),10,Color("fff2b3"))
	for i in 3:
		var x=[135,460,134][i]
		var y=[284,693,304][i]
		if i==0 or i==1:
			var txt=["出征","货架  %d/3"%stock.size()][i]
			var w=[110,154][i]
			medallion(x-w*0.5,y,w,txt,["gate","bag"][i],BONE)
	medallion(76,318,132,"制卡台","forge",GOLD)
	hit(15,32,223,268,"gate")
	hit(20,371,284,253,"forge")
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
	label(1182,548,174,"账簿",24,BONE,1,serif)
	hit(1190,520,151,71,"log")
