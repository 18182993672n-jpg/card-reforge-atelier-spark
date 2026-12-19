extends "res://ink.gd"

var confirm=""
var summary=[]
var codex=[]
var bookpos=0



func overlay():
	hot.clear()
	rect(0,0,1440,810,Color("0c0819bd"))
	var title={"forge":"星灯制卡台","bag":"卡牌仓库","gate":"出征准备","log":"营业账簿","book":"词条图鉴","help":"玩法手册","pause":"途中休息","end":"出征结算"}[panel]
	frame(54,39,1332,733,Color("1d192b"),GOLD)
	draw_rect(Rect2(65,50,1310,711),Color("6b5046"),false,2)
	star(Vector2(111,101),20,GOLD)
	label(151,102,414,title,39,BONE,0,serif)
	rect(94,149,1250,2,EDGE)
	if panel not in ["pause","end"]:
		coin(Vector2(940,103))
		label(970,102,136,db.s.gold,28,GOLD)
		star(Vector2(1134,103),16,VIOLET)
		label(1164,102,87,db.s.dust,26,VIOLET)
	if panel!="end":btn(1260,70,83,62,"×","close",0,null,38)
	match panel:
		"forge":forge_view()
		"bag","gate":bag_view()
		"log":logs_view()
		"book":book_view()
		"help":
			label(112,201,1000,"从一张白卡开始",38,GOLD,0,serif)
			var steps=[
				["01   制卡","点发光的制卡台买卡。每槽可安全重铸三次，新词条会直接覆盖旧词条。"],
				["02   开店","封印后，在仓库调价上架。回到店内看顾客挑卡，价格越低越容易卖出。"],
				["03   出征","装备一张卡，点星门出发。自动瞄准，拖动移动，点闪避躲开红圈。"],
				["04   回店","出征结束消耗装备。星砂可将原创卡制为母版，最多复刻六次。"]
			]
			for i in 4:
				label(120,277+i*77,183,steps[i][0],27,JADE)
				label(321,277+i*77,965,steps[i][1],26)
			label(119,592,1180,"键盘    WASD / 方向键移动     空格闪避     Esc 返回或暂停     ·     自动保存，出征按房间续玩",23,SOFT)
			btn(115,648,242,74,"声音  "+("关" if db.s.muted else "开"),"mute")
			if page=="shop":btn(382,648,242,74,"返回封面","title")
			btn(948,648,376,74,"知道了","close",0,GOLD)
		"pause":
			label(113,210,1195,"第 %d 间     ·     %s"%[trail.run.step+1,db.get_card(trail.run.uid).title],36,GOLD)
			label(114,286,1185,"攻击 %.1f     攻速 %.1f     移速 %.0f     闪躲 %.0f%%     减伤 %.0f%%"%[trail.stats.attack,trail.stats.attack_speed,trail.stats.move_speed,100*trail.stats.evasion,100*trail.stats.damage_reduction],27)
			var words=[]
			for id in trail.ids:
				if id!="":words.append(db.index[id].name)
			paragraph(114,356,1185,"已装备    "+"  /  ".join(words),25,JADE)
			label(114,545,1195,"退出游戏可从本房间入口继续。主动撤退会消耗卡牌，带回一半战利品。",25,PINK)
			btn(112,635,271,76,"撤退回店","ask","retreat")
			btn(408,635,231,76,"声音  "+("关" if db.s.muted else "开"),"mute")
			btn(954,635,367,76,"继续冒险","close",0,JADE)
		"end":
			star(Vector2(720,235),45,GOLD)
			label(194,337,1052,summary[0],57,BONE,1,serif)
			label(187,435,1066,"金币  +%d        星砂  +%d"%[summary[1],summary[2]],40,GOLD,1)
			label(180,534,1080,"「%s」已消耗  ·  奖励已存入仓库"%summary[3],27,SOFT,1)
			btn(520,628,400,80,"返回店铺","home",0,JADE)

func forge_view():
	var d=db.s.draft
	if not d:
		label(98,192,1244,"选择卡胚   ·   买下后立即揭晓全部词条",27,SOFT,1)
		for i in 3:
			var x=317+i*403
			var n=[3,5,8][i]
			var cost=int(db.rules.blanks[str(n)])
			var hover=Rect2(x-165,220,330,493).has_point(mouse)
			card(Vector2(x,407+sin(t*2+i)*5-(9 if hover else 0)),0.95,i,0,"",n)
			label(x-163,607,326,"%s    %d 槽"%[["萤石","琥珀","紫晶"][i],n],30,STARS[i],1)
			hit(x-165,221,330,409,"buy",n)
			btn(x-146,643,292,72,"购买    %d 金币"%cost,"buy",n,STARS[i])
		if db.s.gold<30:
			if db.s.cards.any(func(v):return v.state!="plate"):btn(518,69,339,65,"金币不足，去仓库","bag")
			else:btn(518,69,339,65,"领取公会救济","aid",0,JADE)
		return
	affixes(d,true)

func affixes(c,editable):
	var k=[3,5,8].find(c.base)
	label(442,101,438,"委托  ·  %s卡 +%d 金币  %s"%[db.CATS[db.request_type()],int(db.rules.order_bonus),"已满足" if db.matches_order(c) else ""],23,JADE if db.matches_order(c) else SOFT,1)
	focus=clampi(focus,0,c.ids.size()-1)
	if editable:
		card(Vector2(241,375+sin(t*2)*4),0.91+flash*0.16,k,0,["slime","hero","stag"][k],c.ids.size())
		label(96,578,293,c.title,32,BONE,1,serif)
		label(93,632,302,"累计成本   %d"%c.cost,24,SOFT,1)
		label(93,681,302,"估价   %d 金币"%db.value(c),27,GOLD,1)
	var x=415 if editable else 468
	var w=416 if editable else 392
	var rows=8
	var start=int(focus/rows)*rows
	label(x,191,w,"词条槽    %d / %d"%[focus+1,c.ids.size()],25,GOLD)
	if c.ids.size()>rows:btn(x+w-124,163,124,53,"换页","slot",8 if start==0 else 0)
	for j in mini(rows,c.ids.size()-start):
		var i=j+start
		var id=c.ids[i]
		var a=db.index.get(id,{})
		var hue=HUE[a.polarity] if a else SOFT
		var y=230+j*62
		var chosen=focus==i
		frame(x,y,w,57,Color("41324c") if chosen else PANEL,hue if chosen else Color("544054"))
		label(x+13,y+31,49,"%02d"%(i+1),22,hue,1)
		label(x+70,y+31,w-(154 if editable else 92),a.name if a else "空槽",25,hue if chosen else BONE)
		if editable:
			for m in 3:star(Vector2(x+w-64+m*19,y+31),8,hue if m>=c.used[i] else Color("665264"))
		hit(x,y,w,57,"slot",i)
	var id=c.ids[focus]
	var a=db.index.get(id,{})
	var hue=HUE[a.polarity] if a else SOFT
	var rx=866 if editable else 889
	var width=1340-rx
	frame(rx,178,width,334,PANEL,Color("654f55"))
	label(rx+24,224,width-48,a.name if a else "空槽",32,hue)
	label(rx+24,276,width-48,(db.TYPES[a.polarity]+"  /  "+db.CATS[a.category]) if a else "无效果",23,GOLD)
	paragraph(rx+24,327,width-52,a.description if a else ("可通过重铸重新写入词条。" if editable else "封印时未写入词条。"),23,BONE,6)
	if editable:
		var u=c.used[focus]
		if u<6:
			label(rx,548,width,("剩余 %d 次安全重铸  ·  直接替换"%(3-u)) if u<3 else ("危险重铸  ·  碎卡概率 %d%%"%roundi(db.rules.risk[u-3]*100)),23,SOFT if u<3 else PINK,1)
			btn(rx,583,width,65,"重铸    %d 金币"%db.fee(focus),"roll" if u<3 else "ask","risk",JADE if u<3 else PINK)
		else:label(rx,606,width,"此槽已达到重铸上限",25,PINK,1)
		btn(rx,663,width,68,"封印成卡   ›","finish",0,GOLD)

func pager(x,y,w,idx,total,command):
	btn(x,y,66,55,"‹",command,-1)
	label(x+67,y+27,w-134,"%d / %d"%[idx+1,maxi(1,total)],23,SOFT,1)
	btn(x+w-66,y,66,55,"›",command,1)

func bag_view():
	var all=db.s.cards
	if not all:
		label(149,283,1142,"还没有卡牌",43,BONE,1,serif)
		label(140,375,1160,"完成制卡后，在这里上架出售或装备出征。",27,SOFT,1)
		btn(531,514,378,82,"前往制卡台","forge",0,JADE)
		return
	if not db.get_card(selected):selected=all[0].uid
	var c=db.get_card(selected)
	var start=int(all.find(c)/5)*5
	label(98,191,346,"在售 %d / 3     共 %d 张"%[db.group("listed").size(),all.size()],24,GOLD)
	for j in mini(5,all.size()-start):
		var v=all[j+start]
		var y=233+j*84
		var active=selected==v.uid
		frame(97,y,342,76,Color("43314b") if active else PANEL,GOLD if active else Color("504053"))
		star(Vector2(126,y+38),13,STARS[[3,5,8].find(v.base)])
		label(149,y+38,147,v.title,24,BONE)
		var state={"bag":"复刻" if v.replica else "库存","worn":"已装备","listed":"售 %d"%v.get("price",0),"plate":"母版 ×%d"%v.get("left",0)}
		label(299,y+38,123,state[v.state],21,JADE if v.state=="worn" else GOLD,2)
		hit(97,y,342,76,"choose",v.uid)
	pager(97,670,342,int(start/5),ceili(all.size()/5.0),"cards")
	affixes(c,false)
	match c.state:
		"bag":
			if not c.replica:
				btn(891,530,60,56,"−","price",-1)
				label(959,559,304,"售价  %d   (%d%%)"%[db.amount(c,price),roundi(db.rules.visitors.rates[price]*100)],25,GOLD,1)
				btn(1277,530,60,56,"+","price",1)
				btn(891,601,211,60,"上架","list",0,GOLD)
				btn(1114,601,223,60,"制版 · 4 星砂","ask","plate")
			else:label(895,590,440,"复刻卡仅可装备出征",24,VIOLET,1)
			btn(891,675,446,60,"装备此卡","equip",0,JADE)
		"worn":
			label(890,557,451,"一趟出征结束后消耗此卡",23,PINK,1)
			btn(891,600,446,60,"卸下","remove")
			btn(891,674,446,62,"确认出征   ›","start",0,JADE)
		"listed":
			label(890,570,451,"在售  ·  %d 金币"%c.price,27,GOLD,1)
			btn(891,647,220,72,"下架","remove")
			btn(1120,647,217,72,"回店营业","close",0,JADE)
		"plate":
			label(890,570,451,"剩余可复刻 %d 次"%c.left,26,GOLD,1)
			btn(891,647,446,72,"复刻    1 星砂","copy",0,JADE)

func logs_view():
	var s=db.s
	label(106,195,1190,"来客  %d      成交  %d      营业额  %d      通关  %d"%[s.calls,s.sold,s.sales,s.wins],28,GOLD)
	if not s.logs:label(100,399,1225,"营业和制卡记录会出现在这里",26,SOFT,1)
	for i in mini(8,s.logs.size()-layer*8):
		var e=s.logs[i+layer*8]
		var y=267+48*i
		if i%2==0:rect(98,y-23,1246,46,PANEL)
		label(118,y,159,e[0],22,SOFT)
		label(287,y,709,e[1],24,BONE)
		if e[2]:label(1009,y,165,"%+d 金币"%e[2],23,JADE if e[2]>0 else PINK,2)
		if e[3]:label(1183,y,149,"%+d 星砂"%e[3],23,VIOLET,2)
	pager(512,666,416,layer,ceili(s.logs.size()/8.0),"logs")

func book_view():
	var a=codex[bookpos]
	var start=int(bookpos/7)*7
	label(105,192,1195,"已发现 %d / %d    ·    正向 50%%    负面 20%%    混沌 30%%"%[db.s.known.size(),codex.size()],25,GOLD)
	for j in mini(7,codex.size()-start):
		var v=codex[j+start]
		var y=234+59*j
		frame(106,y,486,54,PANEL,HUE[v.polarity] if a.id==v.id else Color("4a3d4b"))
		star(Vector2(135,y+27),9,HUE[v.polarity] if v.id in db.s.known else SOFT)
		label(163,y+27,408,v.name,23,HUE[v.polarity])
		hit(106,y,486,54,"entry",start+j)
	pager(106,665,486,int(start/7),ceili(codex.size()/7.0),"entries")
	label(651,276,649,a.name,36,HUE[a.polarity])
	label(652,336,649,db.TYPES[a.polarity]+"    /    "+db.CATS[a.category]+("     ·     已发现" if a.id in db.s.known else "     ·     未发现"),24,GOLD)
	paragraph(651,400,649,a.description,26,BONE,6)
	paragraph(651,606,649,a.flavor_text,21,SOFT,4)

func dialog():
	hot.clear()
	rect(0,0,1440,810,Color("0c0819c9"))
	frame(330,219,780,373,PANEL,GOLD)
	label(378,300,684,{"risk":"冒险重铸？","plate":"制作母版？","retreat":"提前撤退？","draft":"暂时离开制卡台？"}[confirm],36,GOLD,1,serif)
	var desc={"risk":"重铸失败会摧毁整张卡，只返还 1 星砂。","plate":"消耗原创卡和 4 星砂。母版可复刻六次，每次另需 1 星砂。","retreat":"消耗出征卡，带回一半战利品。","draft":"保留所有词条和重铸次数，回到制卡台即可继续。"}
	paragraph(392,377,651,desc[confirm],25,BONE)
	btn(399,477,303,73,"取消","cancel")
	btn(735,477,303,73,"确认","agree",0,PINK if confirm in ["risk","retreat"] else JADE)
