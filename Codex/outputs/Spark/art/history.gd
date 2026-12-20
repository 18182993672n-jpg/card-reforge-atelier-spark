extends RefCounted

const NIGHT=Color("171927")
const BRASS=Color("946541")
const SKY=[Color("7fe4cd"),Color("ffb378"),Color("c4a1f8")]

func scene(c,rect,chapter,portrait):
	var accent=SKY[chapter]
	var mid=rect.get_center()
	var left=rect.position.x
	var top=rect.position.y
	var w=rect.size.x
	var h=rect.size.y
	var time=c.t if c.db.s.get("motion",1)>0 else 0.0
	c.frame(left-4,top-4,w+8,h+8,NIGHT,BRASS)
	for i in 40:
		c.rect(left,top+h*i/40.0,w,ceilf(h/40.0)+1,NIGHT.lerp(accent,0.04+0.40*pow(i/40.0,2)))
	var moon=mid+Vector2(w*0.18,-h*0.19)
	c.glow(moon,0.39*w,accent,0.25)
	c.disc(moon,w*0.128,Color("ffe6b4"))
	c.disc(moon-Vector2(w*0.038,w*0.023),w*0.110,NIGHT.lerp(accent,0.14))
	for i in 32:
		var point=Vector2(left+10+(i*73)%int(w-20),top+12+(17*i*i+29*i)%int(h*0.55))
		if point.distance_to(moon)>w*0.14:c.star(point,2+i%3,Color(c.BONE,0.68+0.3*sin(time*2+i)))
	for j in 3:
		for i in 56:
			var y=roundf(top+h*(0.57+0.11*j+0.062*sin(i*0.18+j*2.4)+0.015*sin(i*0.96)))
			c.rect(left+i*w/56,y,ceilf(w/56),top+h-y,NIGHT.lerp(accent,0.18-0.069*j))
	var base=Vector2(mid.x,top+h*0.81)
	c.glow(base-Vector2(0,h*0.32),h*0.40,accent,0.37)
	for j in 3:
		c.draw_line(base-Vector2(0.35*w-15*j,-4*j),base+Vector2(0.35*w-15*j,4*j),Color(accent,0.32-0.08*j),2)
	var size=h*(0.0047 if portrait else [0.0052,0.0048,0.0043][chapter])
	c.draw_set_transform(base+Vector2(c.offset,0),0,Vector2.ONE*size)
	if portrait:c.folk.actor(c,"hero",time,false,false,0,false)
	elif chapter==0:c.folk.actor(c,"stag",time,false,true,0,false)
	elif chapter==1:c.crucible.draw(c,time,0.0,false)
	else:c.oracle.draw(c,time,0.0,false)
	c.scope(180)
	if portrait:c.lantern_art.lamp(c,base-Vector2(w*0.30,h*0.14),minf(1.3,h/360.0),true,time,accent)

func settlement(c,summary):
	var failed=c.trail.dead
	var chapter=c.trail.chapter
	var color=c.PINK if failed else c.GOLD
	scene(c,Rect2(111,182,329,536),chapter,true)
	c.label(123,672,304,summary[3],31,c.BONE,1,c.serif)
	c.label(486,223,842,summary[0],49,color,0,c.serif)
	c.label(488,299,840,"第 %d 幕  ·  %s       探索 %d 房    /    击败 %d 名敌人"%[chapter+1,c.trail.room.title,summary[4],summary[5]],25,c.SOFT)
	c.rect(488,344,823,2,c.EDGE)
	c.coin(Vector2(504,398))
	c.label(538,395,360,"金币   +%d"%summary[1],34,c.GOLD)
	c.star(Vector2(911,397),17,c.VIOLET)
	c.label(942,395,359,"星砂   +%d"%summary[2],34,c.VIOLET)
	var cost="复刻卡已消耗   ·   金币收益不含制版成本" if summary[7] else "卡牌已消耗    ·    制卡成本 %d 金    ·    净得 %+d 金"%[summary[6],summary[1]-summary[6]]
	c.label(490,460,824,cost,24,c.BONE)
	c.frame(488,507,823,104,NIGHT,c.EDGE)
	var note="萤  ·  “走过这么多地方，哪一战让你最舍不得这张卡？”"
	if c.db.s.get("finals",0) and chapter==2 and not failed and c.trail.cleared and c.trail.mode=="boss":
		note="萤  ·  “天快亮了。你看，店门口的灯还为你亮着。”"
	if not c.has_report:note="下次进入战斗后，远征手记会记下你的卡和沿途的战斗。"
	if failed and c.trail.last_loss:
		var loss=c.db.rules.injuries[c.trail.last_loss]
		c.label(512,537,773,"最后一次失血    ·    "+loss[0],24,c.PINK)
		c.label(512,579,773,loss[1],22,c.BONE)
	else:c.label(509,558,780,note,25,c.JADE,1)
	if c.has_report:
		c.btn(862,642,450,80,"翻看手记  ·  重练","history",0,c.GOLD,26)
		c.btn(486,642,356,80,"返回店铺","home",0,c.JADE,28)
	else:c.btn(486,642,826,80,"返回店铺","home",0,c.JADE,28)

func draw(c,report):
	var rules=c.db.rules
	var row=report.battles[c.battle_index]
	var stats=row.stats
	var chapter=row.run.chapter
	var boss=row.run.step==4
	var accent=SKY[chapter]
	var card=report.card
	var mark=rules.inscriptions[stats.mark].name if stats.mark else "未刻印"
	c.label(418,103,460,"最近 %d 次有战斗记录的出征"%int(rules.journal_limit),23,c.SOFT)
	for i in c.db.s.reports.size():
		var record=c.db.s.reports[i]
		var y=176+94*i
		var cur=c.report_index==i
		var hue=c.STARS[[3,5,8].find(record.card.base)]
		var r=Rect2(101,y,299,82)
		c.frame(r.position.x,y,r.size.x,r.size.y,Color("43312b") if cur else c.PANEL,c.GOLD if cur else c.EDGE)
		c.star(Vector2(126,y+26),10,hue)
		c.label(147,y+26,167,record.card.title,23,c.BONE)
		c.label(316,y+26,68,record.result,21,c.PINK if record.result=="失败" else c.JADE,2)
		c.label(118,y+57,267,"#%d  ·  %s  ·  %d 房"%[record.card.uid,("夜巡" if record.night else "普通"),record.rooms],20,c.SOFT)
		c.hit(101,y,299,82,"choose_report",i)
	c.label(437,203,496,"%d 槽 %s   /   %s"%[card.base,rules.dungeon.styles[str(card.base)].name,mark],32,c.GOLD,0,c.serif)
	c.label(949,205,381,"带回 %d 金   ·   %d 星砂"%[report.gold,report.dust],24,c.JADE,2)
	var names=[]
	for id in card.ids:
		if id:names.append(c.db.index[id].name)
	c.paragraph(437,256,894,"   /   ".join(names) if names else "无词条",22,c.SOFT,2)
	var n=report.battles.size()
	var width=minf(99,903.0/n)
	c.rect(445,342,(n-1)*width,3,c.EDGE)
	for i in n:
		var step=report.battles[i]
		var x=433+i*width
		var chosen=i==c.battle_index
		var tone=SKY[step.run.chapter]
		var size=width-5
		c.frame(x,313,size,60,tone.darkened(0.53) if chosen else NIGHT,c.GOLD if chosen else c.EDGE)
		c.label(x+2,342,size-4,"首领" if step.run.step==4 else str(i+1),21,c.BONE if chosen else tone,1)
		if chosen:c.star(Vector2(x+size/2,375),8,c.GOLD)
		c.hit(x-1,310,width-2,68,"choose_room",i)
	scene(c,Rect2(438,401,262,231),chapter,not boss)
	c.label(441,611,255,rules.dungeon.chapters[chapter].boss if boss else row.title,22,c.BONE,1)
	var state="撤退" if stats.get("retired",false) else ("清场" if stats.won else "受挫")
	c.label(727,423,606,"第 %d 幕  ·  %s    /    %s    %.1f 秒"%[chapter+1,row.title,state,stats.time],28,accent)
	c.label(727,477,606,"普攻命中 %d      飞牌 %d      回响 %d"%[stats.normal,stats.fan,stats.echo],23,c.BONE)
	c.label(727,520,606,"护盾吸收 %d      冲刺 %d      精准闪避 %d"%[stats.absorbed,stats.dashes,stats.perfect],23,c.BONE)
	var cause="未损失生命" if not stats.loss else "最后失血  ·  "+rules.injuries[stats.loss][0]
	if stats.lamps:cause+="    点灯 %d / %d"%[stats.lit,stats.lamps]
	c.label(727,562,606,cause,23,c.PINK if stats.loss else c.JADE)
	c.label(727,606,606,"生命 %d → %d    ·    星印 %d 枚    ·    击败 %d 名敌人"%[ceili(row.run.hp),stats.hp,row.run.get("seals",[]).size(),stats.kills],22,c.SOFT)
	c.label(433,693,468,"使用当时的卡和入场状态，不消耗也不结算。",22,c.SOFT)
	c.btn(920,653,411,81,"重练这一战   ›","rehearse",0,c.GOLD,28)
