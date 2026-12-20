extends RefCounted

const GOLD=Color("ffd28b")
const BLUE=Color("101925")
const TONES=[Color("9be5b0"),Color("ffba80"),Color("afaaff"),Color("76edeb"),Color("ecbb5a"),Color("ba9ffa"),Color("ffa585")]

func vow(c):
	var a=c.trail
	var row=a.cfg.pilgrimage.routes[a.chapter]
	c.frame(111,184,526,411,BLUE,c.EDGE)
	c.label(126,221,496,row.name+"   ·   "+a.act.boss,31,GOLD,1,c.serif)
	c.frame(145,268,458,254,Color("20303a"),Color("926645"))
	for i in 9:
		c.rect(163+53*i,277,1,233,Color("34454a"))
		if i<5:c.rect(155,289+50*i,436,1,Color("34454a"))
	var center=Vector2(374,392)
	c.draw_circle(center,30,Color("412335"))
	c.draw_arc(center,30,0,TAU,32,c.PINK,2)
	c.label(center.x-27,center.y,54,"敌",22,c.PINK,1)
	var last=null
	for i in row.path.size():
		var point=Vector2(150+row.path[i][0],268+row.path[i][1])
		if last!=null:
			for k in range(1,13):c.draw_circle(last.lerp(point,k/13.0),2,GOLD)
		c.draw_circle(point,18,BLUE)
		c.draw_arc(point,18,0,TAU,25,GOLD,2.5)
		c.label(point.x-18,point.y,36,str(i+1),24,GOLD,1)
		last=point
	c.label(121,556,507,"先点亮一号灯，下一盏才会出现",22,c.SOFT,1)
	c.label(686,219,639,"带一束光回来",36,c.JADE,0,c.serif)
	c.paragraph(686,295,602,"放弃本次治疗和攻击加成。击败首领前，按图示顺序走进金灯的光环。冲刺穿过也能点亮。",26,c.BONE,4)
	c.label(686,453,607,"清场加赏     %d 金币    +%d 星砂"%[row.gold,row.dust],28,GOLD)
	c.paragraph(686,516,603,"未点全也可过关。奖励进入本次战利品，回店时一起结算。完成后可在账簿里读信。",23,c.SOFT,3)
	c.btn(114,635,521,76,"再想想","close")
	c.btn(685,635,619,76,"接受试炼   ·   本幕有效","take_vow",0,GOLD)

func letters(c,index):
	var s=c.db.s
	var patrons=s.get("patrons",{})
	var relays=s.get("relays",{})
	var count=patrons.size()+relays.size()
	c.label(455,104,402,"已收到  %d / 7"%count,24,GOLD,1)
	for i in 7:
		var name=c.db.PEOPLE[i] if i<4 else c.db.rules.dungeon.pilgrimage.routes[i-4].name+"  ·  萤"
		var got=i in patrons if i<4 else (i-4) in relays
		var r=Rect2(101,174+78*i,327,68)
		c.frame(r.position.x,r.position.y,r.size.x,r.size.y,Color("47332c") if index==i else c.PANEL,GOLD if index==i else c.EDGE)
		c.star(r.position+Vector2(29,34),11,TONES[i] if got else Color("70626a"))
		c.label(153,r.position.y+34,242,name,24,TONES[i] if got else c.SOFT)
		c.hit(r.position.x,r.position.y,r.size.x,r.size.y,"read_letter",i)
	var row=c.db.rules.letters[index] if index<4 else c.db.rules.dungeon.pilgrimage.routes[index-4]
	var note=patrons.get(index,{}) if index<4 else relays.get(index-4,{})
	var accent=TONES[index]
	var name=row.title if index<4 else row.name+"  ·  寻灯回信"
	var who=c.db.PEOPLE[index] if index<4 else "守灯人萤"
	var total=note.get("count",0)
	var text=""
	var line=""
	if note:
		text=(row.again if total>=2 and not c.first_letter else row.first) if index<4 else row.line
		line=("最近一次买走" if index<4 else "最近一次点亮星灯用的卡是")+"「"+note.title+"」"
	elif index<4:
		var like=c.db.CATS[c.db.rules.visitors.likes[index]]
		text=who+"偏爱"+like+"类词条。把这样的卡摆上货架，试着给个合适的价格。"
		line="由这位顾客买下一张卡，收到第一封信。"
	else:
		text="前往"+c.db.rules.dungeon.chapters[index-4].title+"的神龛，选择寻灯试炼。首领倒下前，要亲自走过每一盏灯。"
		line="接受试炼后，再击败这一幕的首领。"
	c.frame(455,175,881,536,Color("1a1d2b"),c.EDGE)
	for j in 80:
		var col=BLUE.lerp(accent,0.06+0.27*(j/80.0))
		c.rect(469,188+j*6.32,255,7,col)
	var mid=Vector2(596,393)
	c.glow(mid-Vector2(0,51),121,accent,0.23)
	c.draw_circle(mid-Vector2(0,45),99,Color(accent,0.18))
	c.draw_arc(mid-Vector2(0,45),99,0,TAU,72,Color(accent,0.67),1.75)
	for j in 23:
		var p=Vector2(489+(j*97)%216,218+(j*73)%385)
		c.star(p,2.5+j%5,Color(accent,0.5+0.42*sin(c.t*1.8+j)))
	c.draw_set_transform(Vector2(c.offset+596,565),0,Vector2.ONE*3.12)
	c.folk.actor(c,row.kind if index<4 else "guest6",c.t,false,false,0,false,Color.WHITE if note else Color("898498"))
	c.scope(180)
	c.label(478,631,238,who,26,accent,1)
	c.label(760,247,534,name if note else "等待来信",34,accent,0,c.serif)
	c.rect(758,292,528,2,c.EDGE)
	c.paragraph(760,350,520,text,26,c.BONE,6)
	c.label(760,551,524,line,21,GOLD)
	if note and index<4 and total>=2:
		c.btn(1057,586,233,66,"读续信   ›" if c.first_letter else "读第一封信","turn_letter",0,c.JADE,22)
	var count_text="成交 %d 次"%total if index<4 else "完成试炼 %d 次"%total
	if index<4 and total==1:count_text+="    ·    再次成交可读续信"
	c.label(760,619,274 if note and index<4 and total>=2 else 524,count_text if note else "信件尚未解锁",22,c.SOFT)
