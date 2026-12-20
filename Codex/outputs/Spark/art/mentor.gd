extends RefCounted

# Derive the next useful action from the live save. No tutorial flags to get out of sync.
func active(db):
	return db.s.get("tips",1)==1 and db.s.next<=3 and db.s.wins==0

func shop(c):
	var db=c.db
	if not active(db):return
	var step=0
	var action="forge"
	var title="第一张卡"
	var text="先选卡胚，再决定卖给谁。"
	var verb="选卡胚"
	if db.s.draft:
		title="继续做「"+db.s.draft.title+"」"
		text="词条已保存。封卡前可以免费试打。"
		verb="回制卡台"
		step=1
	elif db.s.cards:
		step=2
		title="这张卡，留给谁？"
		text="上架赚金币，或装备出征。出征会消耗卡。"
		verb="去仓库"
		action="bag"
		if db.group("listed"):
			title="等一位买家"
			text="留在店里等顾客挑卡，也能回仓库调价。"
			verb="看标价"
		elif db.group("worn"):
			title="准备好出发了吗？"
			text="先检查装备。出征结算时会消耗这张卡。"
			verb="看装备"
			action="gate"
		elif db.s.cards.any(db.can_deliver):
			title="萤还在等你"
			text="可以当面交卡，也能留着自己用。"
			verb="看报价"
			action="lantern"
	elif db.lantern_goal():
		title="萤想要「"+db.rules.inscriptions[db.lantern_goal()].name+"」"
		text="凑齐配方，再点紫色栏启用刻印。"
	elif db.s.next>1:
		title="再做一张？"
		text="试试另一种卡胚，看看飞牌有什么不同。"
	c.frame(565,678,760,111,Color("1c1924f5"),c.EDGE)
	c.draw_circle(Vector2(625,733),37,Color("352734"))
	c.draw_arc(Vector2(625,733),39,0,TAU,40,c.GOLD,2)
	c.draw_set_transform(Vector2(625,766),0,Vector2.ONE*0.68)
	c.folk.actor(c,"hero",c.t,false,false,0,false)
	c.scope(0)
	for i in 3:c.rect(675+i*40,694,35,4,c.JADE if i<=step else c.EDGE)
	c.label(675,723,414,title,25,c.GOLD)
	c.label(675,757,414,text,21,c.BONE)
	c.btn(1100,700,155,67,verb,action,0,c.JADE,24)
	c.btn(1260,700,58,67,"×","setting",["tips",0],null,31)

func purchase(c):
	var order=c.db.lantern_goal()
	c.label(661,23,382,"第一步    ·    选卡胚" if c.db.s.next==1 else "卡胚决定出征流派",22,c.JADE,1)
	c.label(661,52,382,"萤需要「"+c.db.rules.inscriptions[order].name+"」" if order else "三槽省钱，八槽更容易凑齐刻印",19,c.BONE,1)

# The hint is never a transaction. Ranking applies only to one safe ordinary draw.
func lesson(db,focus):
	var d=db.s.draft
	var key=d.get("goal","")
	var mark=db.imprint(d)
	if not key:key=mark
	if not key:
		for k in db.rules.inscriptions:
			if not db.ingredients(d,k).has(-1):
				return ["已有可用刻印   ›","点此查看，启用和切换都免费","marks",0]
		return ["选一个想做的刻印   ›","追踪配方后可比较各槽概率","marks",0]
	var name=db.rules.inscriptions[key].name
	var parts=db.ingredients(d,key)
	if not parts.has(-1):
		if mark!=key:return ["已凑齐「"+name+"」   ›","先点此启用，封卡后就不能换了","marks",0]
		if db.ingredients(d,key,focus).has(-1):
			return ["小心，这一槽是关键材料   ›","洗掉可能失去"+name+"，点此看配方","marks",0]
		return ["试试「"+name+"」   ›","免费试打不消耗卡牌和金币","practice",0]
	var missing=[]
	for ix in parts.size():
		if parts[ix]<0:
			var tag=db.rules.inscriptions[key].need[ix]
			missing.append(db.CATS.get(tag,db.TYPES.get(tag,"")))
	var head="还缺"+"和".join(missing)
	if missing.size()>1:return [head+"   ›","需要两个不同槽，点此查看配方","marks",0]
	var top=-1
	var odds=0.0
	var fee=0
	for i in d.ids.size():
		var cost=0 if db.free_slot(d,i) else db.fee(i)
		if d.used[i]>=db.rules.safe or cost>db.s.gold:continue
		var p=db.mark_chance(d,i,key)
		if p>odds+0.0000001 or (p>0 and is_equal_approx(p,odds) and cost<fee):
			top=i
			odds=p
			fee=cost
	if top<0:return [head+"   ›","安全一抽无法凑齐，可以换个目标","marks",0]
	if top==focus:return [head+"  ·  本槽 %.1f%%   ›"%(odds*100),"下一抽立即替换，点此可看配方","marks",0]
	return [head+"  ·  看看第 %d 槽   ›"%(top+1),"安全一抽 %.1f%% 凑齐，点此只选槽"%(odds*100),"slot",top]

func forge(c):
	var note=lesson(c.db,c.focus)
	c.frame(658,5,389,68,Color("272435"),Color("887150"))
	c.label(668,25,369,note[0],22,c.GOLD,1)
	c.label(668,52,369,note[1],19,c.BONE,1)
	c.hit(658,5,389,68,"mentor")

func options(c):
	var rows=[
		["tips","新手指引","前两张卡可看选槽建议，随时关闭。",["关闭","开启"],1],
		["motion","战斗动效","调节震屏和残影，保留攻击预警。",["精简","轻微","完整"],1],
		["bgm","背景音乐","大菜单的声音开关可同时静音。",["关","轻柔","标准"],2],
		["sfx","战斗及界面音效","受击、飞牌、打铁和按键的音量。",["关","轻柔","标准"],2]]
	for i in rows.size():
		var row=rows[i]
		var y=180+110*i
		c.label(118,y+23,498,row[1],29,c.GOLD)
		c.label(118,y+65,559,row[2],22,c.SOFT)
		for j in row[3].size():
			var on=c.db.s.get(row[0],row[4])==j
			c.btn(724+201*j,y+8,190,70,("✓  " if on else "")+row[3][j],"setting",[row[0],j],c.JADE if on else null,24)
		c.rect(115,y+99,1204,1,c.EDGE)
	c.btn(115,648,342,72,"总声音  "+("关" if c.db.s.muted else "开"),"mute")
	c.btn(963,648,360,72,"返回","close",0,c.JADE)
