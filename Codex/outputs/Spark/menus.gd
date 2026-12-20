extends "res://ink.gd"

var confirm=""
var target_type=""
var journal_art=preload("res://art/journal.gd").new()
var guild_view=preload("res://art/guild.gd").new()
var night=false
var summary=[]
var receipt=false
var letter_from=""
var codex=[]
var bookpos=0
var letter_index=0
var first_letter=false
var report_index=0
var battle_index=0
var has_report=false
var rehearsal={}
var history_art=preload("res://art/history.gd").new()



func overlay():
	hot.clear()
	rect(0,0,1440,810,Color("0c0819bd"))
	if panel=="lantern":
		forge_art._frame(self,Rect2(54,39,1332,733),66,true)
		forge_art._steel(self,Rect2(68,53,1304,705),48)
		lantern_art.draw(self)
		return
	var title={"retry":"暂未结算","history":"远征手记","journal":"旅人来信","vow":"寻灯试炼","options":"游戏设置","marks":"星纹刻印","guide":"引导重铸","guild":"工坊改造","forge":"星灯制卡台","bag":"卡牌仓库","gate":"出征准备","log":"营业账簿","book":"词条图鉴","help":"玩法手册","pause":"途中休息","end":"出征结算"}[panel]
	forge_art._frame(self,Rect2(54,39,1332,733),66,true)
	forge_art._steel(self,Rect2(68,53,1304,705),48)
	draw_rect(Rect2(65,50,1310,711),Color("6b5046"),false,2)
	star(Vector2(111,101),20,GOLD)
	label(151,102,414,title,39,BONE,0,serif)
	rect(94,149,1250,2,EDGE)
	if panel not in ["pause","end"]:
		coin(Vector2(940,103))
		label(970,102,136,db.s.gold,28,GOLD)
		star(Vector2(1134,103),16,VIOLET)
		label(1164,102,87,db.s.dust,26,VIOLET)
	if panel not in ["end","retry"]:btn(1260,70,83,62,"×","close",0,null,38)
	match panel:
		"vow":journal_art.vow(self)
		"journal":journal_art.letters(self,letter_index)
		"retry":
			label(140,279,1160,"存档写入失败",43,PINK,1,serif)
			label(140,370,1160,"掉落尚未入账，出征卡仍保留。检查可用空间后再试一次。",29,BONE,1)
			label(140,438,1160,"如果退出游戏，下次将从最近保存的房间入口继续。",25,SOFT,1)
			btn(458,548,524,83,"重新保存并结算","retry_settle",0,GOLD,29)
		"history":history_art.draw(self,db.s.reports[report_index])
		"marks":marks_view()
		"guide":guide_view()
		"bag","gate":bag_view()
		"guild":guild_view.draw(self,t)
		"log":logs_view()
		"book":book_view()
		"options":mentor.options(self)
		"help":
			label(112,201,1000,"从一张白卡开始",38,GOLD,0,serif)
			var steps=[
				["01   制卡","点柜台选白卡。重铸会立即随机替换本槽，三次安全机会用完后有碎卡风险。"],
				["02   开店","封卡后调价上架，或点货架边的萤接专单。按 L 查看，交付原创卡可点亮一盏灯。"],
				["03   出征","清怪开门，按 M 查看地图。击败首领后选回店或深入，共三幕，星印可继承。"],
				["04   回店","出征结束消耗装备。星砂可将原创卡制为母版，最多复刻六次。"]
			]
			if touch_ui:
				steps[1][1]="封卡后调价上架，或点货架边的萤接专单。交付原创卡可点亮一盏灯。"
				steps[2][1]="清怪开门，点右上角的小地图查看路线。击败首领后选回店或深入，共三幕。"
			for i in 4:
				label(120,277+i*77,183,steps[i][0],27,JADE)
				label(321,277+i*77,965,steps[i][1],26)
			label(119,592,1180,"左手用摇杆移动，右手点飞牌或闪避。点右上角暂停。自动保存，出征按房间续玩。" if touch_ui else "键盘    WASD / 方向键移动     Q 飞牌    空格闪避     Esc 返回或暂停     ·     自动保存，出征按房间续玩",23,SOFT)
			btn(115,648,242,74,"声音  "+("关" if db.s.muted else "开"),"mute")
			if page=="shop":btn(382,648,242,74,"返回封面","title")
			btn(649,648,274,74,"游戏设置","options")
			btn(948,648,376,74,"知道了","close",0,GOLD)
		"pause":
			label(113,210,1195,"%s     ·     %s"%[trail.room.title,db.get_card(trail.run.uid).title],36,GOLD)
			label(114,286,1185,"攻击 %.1f     攻速 %.1f     移速 %.0f     闪躲 %.0f%%     减伤 %.0f%%"%[trail.stats.attack,trail.stats.attack_speed,trail.stats.move_speed,100*trail.stats.evasion,100*trail.stats.damage_reduction],27)
			var words=[]
			for id in trail.ids:
				if id!="":words.append(db.index[id].name)
			paragraph(114,356,1185,"已装备    "+"  /  ".join(words),25,JADE)
			var badges=[]
			for i in trail.run.get("seals",[]):badges.append(trail.cfg.seals[i].name)
			label(114,478,1185,("" if touch_ui else "Q ")+"飞牌 × %d    护盾 %d / %d    冲刺 %.2f 秒    星印  %s"%[trail.fan_size,trail.ward,trail.ward_max,trail.dash_cd," · ".join(badges) if badges else "未获得"],25,GOLD)
			label(114,545,1195,"退出游戏可从本房间入口继续。主动撤退会消耗卡牌，带回一半战利品。",25,PINK)
			btn(112,635,271,76,"撤退回店","ask","retreat")
			btn(408,635,231,76,"声音  "+("关" if db.s.muted else "开"),"mute")
			btn(660,635,270,76,"游戏设置","options")
			btn(954,635,367,76,"继续冒险","close",0,JADE)
		"end":
			history_art.settlement(self,summary)

func trial_report(current,previous,original={}):
	scope(0)
	rect(0,0,1800,810,Color("0c0a16b8"))
	forge_art._frame(self,Rect2(265,104,1270,594),76,true)
	forge_art._steel(self,Rect2(278,117,1244,568),76)
	var hue=JADE if current.won else PINK
	var title="试打通关" if current.won else "试打结束"
	star(Vector2(350,185),22,hue)
	if original:title="重练成功" if current.won else "重练结束"
	label(395,184,315,title,44,hue,0,serif)
	if original:
		label(724,185,731,"%s    ·    %s    ·    练习不结算"%[original.title,trail.style.name],29,BONE,2)
	else:
		label(724,185,731,"%s    ·    %s    ·    击败 %d / %d"%[db.s.draft.title,trail.style.name,current.kills,current.enemies],29,BONE,2)
	rect(330,233,1140,2,EDGE)
	var headings=["刻印","用时","普攻命中","飞牌命中","回响命中","护盾吸收","冲刺次数","剩余生命"]
	for i in headings.size():
		label(423+131*i,274,130,headings[i],23,SOFT,1)
	rect(320,304,1160,68,Color("283139") if current.won else Color("37232a"))
	trial_row(current,337,"本次",hue)
	if previous:
		trial_row(previous,412,"原战" if original else "上次",SOFT)
	else:
		label(332,413,1136,"用同一张草稿再试一次，就能对比两次战绩。",25,SOFT,1)
	if original:
		var note="原战记录已保留。练习不消耗卡牌，也不会改变店铺和出征进度。"
		if not current.won and current.loss:note=db.rules.injuries[current.loss][1]
		elif original.stats.lamps:note="本次点灯 %d / %d   ·   原战点灯 %d / %d   ·   练习不解锁回信"%[current.lit,original.stats.lamps,original.stats.lit,original.stats.lamps]
		label(332,488,1136,note,25,GOLD,1)
		btn(524,537,353,86,"再练一次","rehearse",0,GOLD,29)
		btn(923,537,353,86,"返回手记","return_card",0,JADE,29)
		return
	var hint="试打不结算收益，草稿与重铸次数已保留。"
	if previous and previous.enemies!=current.enemies:hint="上次有 %d 名敌人，本次敌人数已变化。"%previous.enemies
	elif not current.fan:hint="飞牌还没有命中。走出掩体，点金色飞牌。"
	elif current.mark:hint=db.rules.inscriptions[current.mark].name+"    ·    "+db.rules.inscriptions[current.mark].desc
	if current.perfect or current.parries:hint="精准闪避 %d 次   ·   击碎敌弹 %d 枚   ·   "%[current.perfect,current.parries]+hint
	label(332,488,1136,hint,25,GOLD,1)
	btn(524,537,353,86,"再试一次","practice",0,GOLD,29)
	btn(923,537,353,86,"继续制卡","return_card",0,JADE,29)

func trial_row(result,y,caption,hue):
	label(322,y,105,caption,25,hue,1)
	var name=db.rules.inscriptions[result.mark].name if result.mark else "未启用"
	var elapsed="%.1f 秒"%result.time if result.won else ("%.1f 秒退" if result.get("retired",false) else "%.1f 秒败")%result.time
	var items=[name,elapsed,result.normal,result.fan,result.echo,result.absorbed,result.dashes,result.hp]
	for i in items.size():
		label(423+131*i,y,130,items[i],27,PINK if not result.won and i==1 else hue,1)

func forge_view():
	var d=db.s.draft
	if d:
		focus=clampi(focus,0,d.ids.size()-1)
		forge_art.show_ui(self,d)
	else:
		brass.purchase(self)
		if db.s.gold<db.rules.blanks["3"] and not db.s.cards.any(func(v):return v.state!="plate"):
			btn(684,736,432,58,"领取公会救济","aid",0,GOLD)
	brass.header(self)
	if mentor.active(db) and not d:
		mentor.purchase(self)
	elif not d and db.lantern_goal():
		var name=db.rules.inscriptions[db.lantern_goal()].name
		label(672,40,366,"萤需要「"+name+"」",24,JADE,1)
	if d:
		btn(53,9,264,60,shortcut("免费试打","T"),"practice",0,JADE,23)
		if mentor.active(db):
			mentor.forge(self)
			return
		var style=db.rules.dungeon.styles[str(d.base)]
		label(666,23,374,"出征  ·  "+style.name,20,JADE,1)
		var goal=d.get("goal","")
		if not goal:goal=db.imprint(d)
		if goal:
			var verb="凑齐" if db.ingredients(d,goal).has(-1) else "保留"
			label(660,52,390,"各槽显示下一抽"+verb+"组合的概率",19,VIOLET,1)
		else:label(666,52,374,style.desc,18,GOLD,1)

func affixes(c):
	var k=[3,5,8].find(c.base)
	if db.can_deliver(c):
		btn(458,70,393,62,"交给萤   ·   %d 金  ›"%db.lantern_price(c),"lantern",0,JADE,23)
	elif c.state=="worn" and db.s.wins:
		btn(458,70,393,62,"夜巡  ·  强敌加赏  ›" if night else "普通出征  ·  切换难度  ›","difficulty",0,PINK if night else JADE,23)
	else:label(442,101,438,"委托  ·  %s卡 +%d 金币  %s"%[db.CATS[db.request_type()],int(db.rules.order_bonus),"已满足" if db.matches_order(c) else ""],23,JADE if db.matches_order(c) else SOFT,1)
	focus=clampi(focus,0,c.ids.size()-1)


	var x=468
	var w=392
	var rows=8
	var start=int(focus/rows)*rows
	var key=db.imprint(c)
	label(x,191,w,("刻印  ·  "+db.rules.inscriptions[key].name) if key else "词条槽    %d / %d"%[focus+1,c.ids.size()],25,JADE if key else GOLD)
	if c.ids.size()>rows:btn(x+w-124,163,124,53,"换页","slot",8 if start==0 else 0)
	for j in mini(rows,c.ids.size()-start):
		var i=j+start
		var id=c.ids[i]
		var a=db.index.get(id,{})
		var hue=HUE[a.polarity] if a else SOFT
		var y=230+j*62
		var chosen=focus==i
		frame(x,y,w,57,Color("503420") if chosen else PANEL,hue if chosen else Color("544054"))
		label(x+13,y+31,49,"%02d"%(i+1),22,hue,1)
		label(x+70,y+31,w-92,a.name if a else "空槽",25,hue if chosen else BONE)

		hit(x,y,w,57,"slot",i)
	var id=c.ids[focus]
	var a=db.index.get(id,{})
	var hue=HUE[a.polarity] if a else SOFT
	var rx=889
	var width=1340-rx
	frame(rx,178,width,334,PANEL,Color("654f55"))
	label(rx+24,224,width-48,a.name if a else "空槽",32,hue)
	label(rx+24,276,width-48,(db.TYPES[a.polarity]+"  /  "+db.CATS[a.category]) if a else "无效果",23,GOLD)
	paragraph(rx+24,327,width-52,a.description if a else "封印时未写入词条。",23,BONE,6)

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
		frame(97,y,342,76,Color("563622") if active else PANEL,GOLD if active else Color("504053"))
		star(Vector2(126,y+38),13,STARS[[3,5,8].find(v.base)])
		label(149,y+38,147,v.title,24,BONE)
		var state={"bag":"复刻" if v.replica else "库存","worn":"已装备","listed":"售 %d"%v.get("price",0),"plate":"母版 ×%d"%v.get("left",0)}
		label(299,y+38,123,state[v.state],21,JADE if v.state=="worn" else GOLD,2)
		hit(97,y,342,76,"choose",v.uid)
	pager(97,670,342,int(start/5),ceili(all.size()/5.0),"cards")
	affixes(c)
	match c.state:
		"bag":
			if not c.replica:
				btn(891,530,60,56,"−","price",-1)
				var forecast=db.quote(c,price)
				label(959,544,304,"标价 %d   ·   净得 %+d"%[db.amount(c,price),forecast.net],22,GOLD,1)
				label(959,574,304,("单次看卡约 %.1f%% 成交"%(forecast.chance*100)) if forecast.chance>0 else "超出预算，请降价",19,JADE if forecast.chance>0 else PINK,1)
				btn(1277,530,60,56,"+","price",1)
				if forecast.chance<=0 and db.reachable_price(c,price)>=0:
					btn(891,601,211,60,"调到可售价格","adjust",0,GOLD,22)
				else:btn(891,601,211,60,"上架","list",0,GOLD)
				btn(1114,601,223,60,"制版 · %d 星砂"%int(db.rules.drops.plate),"ask","plate")
			else:label(895,590,440,"复刻卡仅可装备出征",24,VIOLET,1)
			btn(891,675,446,60,"装备此卡   ·   飞牌 × %d"%db.fan_count(c),"equip",0,JADE)
		"worn":
			var hard=db.rules.dungeon.hard
			label(890,537,451,("夜巡通关额外 +%d 金  +%d 星砂"%[hard.win_bonus,hard.dust_bonus]) if night else db.rules.dungeon.styles[str(c.base)].desc,20,JADE,1)
			label(890,573,451,("" if touch_ui else "Q ")+"飞牌 × %d   ·   结算消耗此卡"%db.fan_count(c),21,PINK,1)
			btn(891,600,446,60,"卸下","remove")
			btn(891,674,446,62,"确认夜巡   ›" if night else "确认出征   ›","start",0,PINK if night else JADE)
		"listed":
			label(890,570,451,"在售  ·  %d 金币"%c.price,27,GOLD,1)
			btn(891,647,220,72,"下架","remove")
			btn(1120,647,217,72,"回店营业","close",0,JADE)
		"plate":
			label(890,570,451,"剩余可复刻 %d 次"%c.left,26,GOLD,1)
			btn(891,647,446,72,"复刻    %d 星砂"%int(db.rules.drops.copy),"copy",0,JADE)

func logs_view():
	var s=db.s
	if s.get("reports",[]):btn(351,70,242,62,"远征手记   ›","history",0,GOLD,23)
	btn(614,70,282,62,"旅人来信  ·  %d / 7   ›"%(s.get("patrons",{}).size()+s.get("relays",{}).size()),"journal",0,JADE,23)
	label(106,195,1190,"成交 %d    营业额 %d    凯旋 %d    最深 %d 幕    全通 %d"%[s.sold,s.sales,s.wins,s.get("deepest",0),s.get("finals",0)],28,GOLD)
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
	label(378,300,684,{"unmarked":"要把这张卡留给萤吗？","offer":"把这张卡交给萤？","night":"确认夜巡挑战？","upgrade":"确认永久改造？","empty":"保留空槽完成制卡？","risk":"冒险重铸？","plate":"制作母版？","retreat":"提前撤退？","draft":"暂时离开制卡台？"}[confirm],36,GOLD,1,serif)
	var desc={"empty":"完成后无法再填入词条。取消可返回制卡器，继续处理空槽。","risk":"重铸失败会摧毁整张卡，只返还 1 星砂。","plate":"消耗原创卡和 4 星砂。母版可复刻六次，每次另需 1 星砂。","retreat":"消耗出征卡，带回一半战利品。","draft":"保留所有词条和重铸次数，回到制卡台即可继续。"}
	if confirm=="unmarked":
		desc.unmarked="已经凑齐「"+db.rules.inscriptions[db.lantern_goal()].name+"」，还没启用。直接封卡可以上架或出征，不能交给萤。她会等下一张。"
	if confirm=="offer":
		var card=db.get_card(selected)
		var income=db.lantern_price(card)
		desc.offer="交出「%s」获得 %d 金，净得 %+d 金。交付后无法再用这张卡出征。"%[card.title,income,income-card.cost]
	if confirm=="night":
		var hard=db.rules.dungeon.hard
		desc.night="每个战斗房多 %d 名小怪，敌人生命 +%d%%、伤害 +%d%%、移速 +%d%%。失败仍消耗卡牌。"%[hard.extra,roundi((hard.hp-1)*100),roundi((hard.damage-1)*100),roundi((hard.speed-1)*100)]
	if confirm=="upgrade":
		var item=db.rules.guild[db.s.get("guild",0)]
		desc.upgrade="消耗 %d 金币和 %d 星砂，建造%s。%s。"%[item.gold,item.dust,item.name,item.desc]
	if confirm=="risk":
		var risk=roundi(db.risk(db.s.draft.used[focus])*100)
		desc.risk="花费 %d 金币，有 %d%% 的概率碎卡。碎卡后只返还 %d 星砂。"%[db.fee(focus),risk,db.rules.shard]
	paragraph(392,377,651,desc[confirm],25,BONE)
	if confirm=="unmarked":
		btn(399,477,303,73,"去启用刻印","review",0,JADE)
		btn(735,477,303,73,"照常封卡","agree",0,GOLD)
		return
	btn(399,477,303,73,"取消","cancel")
	btn(735,477,303,73,"确认","agree",0,PINK if confirm in ["risk","retreat"] else JADE)

func marks_view():
	var d=db.s.draft
	var current=db.imprint(d)
	label(108,189,1200,"每张卡可激活一枚刻印。封卡前免费切换，重铸失去所需词条时自动解除。",25,SOFT)
	var j=0
	for key in db.rules.inscriptions:
		var row=db.rules.inscriptions[key]
		var parts=db.ingredients(d,key)
		var ready=not parts.has(-1)
		var chosen=key==current
		var x=102+(j%2)*628
		var y=227+floori(j/2.0)*203
		var hue=[GOLD,VIOLET,JADE,Color("ff996e")][j]
		frame(x,y,606,184,Color("302536") if chosen else PANEL,hue if ready else EDGE)
		mark_icon(Vector2(x+37,y+39),key,hue)
		label(x+70,y+41,337,row.name+("  ·  萤的委托" if db.lantern_goal()==key else ""),31,hue,0,serif)
		if ready:btn(x+431,y+15,158,58,"已启用" if chosen else "启用","inscribe",key,JADE if chosen else GOLD,23)
		else:
			var pinned=d.get("goal","")==key
			btn(x+431,y+15,158,58,"取消追踪" if pinned else "追踪","track","" if pinned else key,VIOLET,22)
		label(x+22,y+95,562,row.desc,24,BONE)
		for k in parts.size():
			var ix=parts[k]
			var tag=row.need[k]
			var name=db.CATS.get(tag,db.TYPES.get(tag,""))
			label(x+22+k*280,y+145,272,name+"   "+("缺少" if ix==-1 else "✓  槽 %02d"%(ix+1)),23,PINK if ix==-1 else JADE)
		j+=1
	if current:btn(108,647,263,73,"解除刻印","inscribe","",PINK)
	elif d.get("goal",""):btn(108,647,263,73,"取消追踪","track","",VIOLET)
	else:label(110,681,770,"追踪缺少的组合，可逐槽查看下一抽凑齐的概率。",24,SOFT)
	btn(965,647,365,73,"返回制卡台","close",0,GOLD)

func guide_view():
	var d=db.s.draft
	var old=db.index.get(d.ids[focus],{}).get("name","空槽")
	var reason=db.temper_error(d,focus)
	var fee=db.fee(focus)+int(db.rules.temper.extra)
	label(107,193,1216,"槽 %02d    %s    ·    选一个类别，提高本次抽中该类词条的概率。"%[focus+1,old],26,BONE)
	var normal=db.distribution(d)
	var weighted=db.distribution(d,target_type)
	var before={}
	var after={}
	for id in normal:
		var cat=db.index[id].category
		before[cat]=before.get(cat,0.0)+normal[id]
		after[cat]=after.get(cat,0.0)+weighted.get(id,0.0)
	for j in db.rules.orders.size():
		var cat=db.rules.orders[j]
		var x=107+248*j
		var picked=target_type==cat
		var hue=JADE if picked else SOFT
		frame(x,243,230,196,Color("223738") if picked else PANEL,JADE if picked else EDGE)
		hit(x,243,230,196,"target",cat)
		btn(x+11,254,208,65,db.CATS[cat]+("  ·  委托" if cat==db.request_type() else ""),"target",cat,JADE if picked else GOLD,24)
		label(x+8,350,214,"普通  %.1f%%"%(100*before.get(cat,0)),22,SOFT,1)
		label(x+8,396,214,"引导  %.1f%%"%(100*after.get(cat,0)),26,hue,1)
	var info=db.order_advice(d,focus,target_type)
	label(110,484,1220,"引导后整卡符合货架委托的概率   %.1f%%     ·     仍会随机抽取，立即覆盖原词条。"%(info.prob*100),25,GOLD)
	label(110,540,1220,"每张卡限一次，占用一次安全重铸。基础费 %d 金，另付 %d 金。即时词条仍会生效。"%[db.fee(focus),db.rules.temper.extra],23,SOFT)
	var mark=db.imprint(d)
	var goal=d.get("goal","")
	if not goal:goal=mark
	if not reason and goal:
		var pct=db.mark_chance(d,focus,goal,target_type)*100
		var verb="凑齐" if db.ingredients(d,goal).has(-1) else "保留"
		var msg="%s「%s」普通 %.1f%%    →    引导 %.1f%%"%[verb,db.rules.inscriptions[goal].name,db.mark_chance(d,focus,goal)*100,pct]
		if mark and db.ingredients(d,mark,focus).has(-1):msg+="    ·    可能解除"+db.rules.inscriptions[mark].name
		label(110,591,1200,msg,24,JADE)
	elif mark and db.ingredients(d,mark,focus).has(-1):label(110,591,1200,"替换本槽可能解除「"+db.rules.inscriptions[mark].name+"」刻印",24,PINK)
	btn(108,647,310,73,"返回制卡台","close")
	if reason:label(635,684,686,reason,25,PINK,2)
	else:btn(835,647,494,73,"引导%s  ·  支付 %d 金"%[db.CATS[target_type],fee],"temper",0,JADE)

func mark_icon(p,key,hue):
	draw_circle(p,23,INK)
	draw_arc(p,22,0,TAU,32,Color(hue,0.55),2)
	match key:
		"fan":
			for j in [-1,0,1]:
				var up=Vector2.UP.rotated(j*0.47)
				var point=p+Vector2(0,10)+up*22
				draw_line(p+Vector2(0,12),point,hue,2)
				star(point,5,hue)
		"dash":
			for j in [-1,0,1]:
				var mid=p+Vector2(j*3,7*j)
				draw_line(mid-Vector2(11,0),mid+Vector2(6,0),hue,3)
				draw_arc(mid+Vector2(6,-3),3,-PI*0.66,PI*0.5,8,hue,2)
		"ward":
			var rim=PackedVector2Array([p+Vector2(-12,-10),p+Vector2(0,-14),p+Vector2(12,-10),p+Vector2(10,6),p+Vector2(0,15),p+Vector2(-10,6),p+Vector2(-12,-10)])
			draw_polyline(rim,hue,3)
			star(p,7,hue)
		"sale":
			draw_polyline(PackedVector2Array([p+Vector2(-15,-5),p+Vector2(-8,-12),p+Vector2(8,-12),p+Vector2(15,-5),p+Vector2(0,13),p+Vector2(-15,-5),p+Vector2(15,-5)]),hue,2)
			draw_line(p+Vector2(-6,-5),p+Vector2(0,13),hue,2)
			draw_line(p+Vector2(6,-5),p+Vector2(0,13),hue,2)
