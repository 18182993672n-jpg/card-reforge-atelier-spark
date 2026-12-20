extends RefCounted

const BRASS=Color("b8844c")
const DUSK=Color("111723")
const MOON=Color("ffe9b6")
const LIGHT=[Color("ffcb70"),Color("7beade"),Color("cfacff")]

# The same hanging lamp marks a conversation, an accepted order and a delivery.
func lamp(c,p,s,lit,t,hue):
	var flame=0.88+0.09*sin(3.7*t)+0.03*cos(t*8.2)
	var center=p+Vector2(sin(t*1.6)*1.8,0)*s
	var dim=Color("604349")
	if lit:c.glow(center,57*s,hue,0.46*flame)
	c.draw_line(p-Vector2(0,37*s),center,Color("3b2523"),3*s)
	for part in [[-15,-18,30,35,"281a20"],[-11,-15,22,28,"674335"],[-17,-20,34,5,"ca8d50"],[-10,-24,20,4,"e0af6e"],[-16,14,32,4,"b47a42"],[-6,18,12,6,"8c5133"]]:
		c.draw_rect(Rect2(center+Vector2(part[0],part[1])*s,Vector2(part[2],part[3])*s),Color(part[4]))
	c.draw_rect(Rect2(center-Vector2(10,14)*s,Vector2(20,26)*s),hue.darkened(0.18) if lit else dim)
	for side in [-1,1]:
		var rib=center+Vector2(side*7,0)*s
		c.draw_line(rib-Vector2(0,15)*s,rib+Vector2(0,13)*s,Color("633531"),1.7*s)
	c.star(center,10*s*flame,MOON if lit else BRASS)
	if lit:
		for j in 4:
			var u=fposmod(t*0.37+j*0.25,1)
			var at=center+Vector2(sin(j*3.9+u*3)*19,-16-41*u)*s
			c.draw_rect(Rect2(at,Vector2.ONE*3*s),Color(hue,1-u))

func shop(c,keeper):
	var done=c.db.s.get("lights",[]).size()
	var goal=c.db.lantern_goal()
	for i in LIGHT.size():
		lamp(c,Vector2(308+i*53,104),0.82,i<done,c.t+i,LIGHT[i])
	var p=keeper.p*3
	var title="萤  ·  归灯委托"
	if goal:title="萤  ·  "+c.db.rules.inscriptions[goal].name
	elif done==LIGHT.size():title="萤  ·  灯火长明"
	var y=round(p.y-193+3*sin(c.t*2))
	c.forge_art._fill(c,Rect2(p.x-109,y,246,56),8,Color("251c1c"))
	c.forge_art._rim(c,Rect2(p.x-109,y,246,56),8,BRASS,2)
	lamp(c,Vector2(p.x-77,y+29),0.71,true,c.t,c.GOLD)
	c.label(p.x-55,y+27,181,title+"  ›",22,c.GOLD,1)
	c.hit(p.x-112,y-7,255,74,"lantern")
	c.hit(p.x-20,p.y-124,63,132,"lantern")

func portrait(c,stage,done):
	var x=108
	var w=378
	var mid=x+w*0.5
	var tone=LIGHT[stage]
	c.frame(x-5,99,w+10,599,DUSK,BRASS)
	for i in 74:
		var color=Color("151b34").lerp(Color("543956"),i/74.0).lerp(tone,0.17*pow(i/74.0,3))
		c.rect(x,104+i*6,w,6,color)
	var moon=Vector2(mid+67,212)
	c.glow(moon,115,MOON,0.32)
	c.draw_circle(moon,53,MOON)
	c.draw_circle(moon-Vector2(14,9),47,Color("30304b"))
	for j in 50:
		var pos=Vector2(x+10+(j*107)%357,119+(j*j*23+j*7)%216)
		if pos.distance_to(moon)>57:c.star(pos,1.6+(j%4),Color(MOON,0.56+0.4*sin(c.t*1.9+j)))
	for layer in 3:
		for i in 63:
			var h=296+layer*68+31*sin(i*0.17+layer*2.4)+13*cos(i*0.07+layer)+5*sin(i*0.47)
			c.rect(x+i*6,round(h),6,548-round(h),[Color("3a3451"),Color("272a43"),Color("181e32")][layer])
	for dir in [-1,1]:
		if stage==1:
			for j in 6:
				var root=Vector2(mid+dir*(49+j*19),505)
				var tip=root+Vector2(dir*(j%3-1)*11,-97-(j*47%124))
				var shard=PackedVector2Array([tip,tip+Vector2(17,32),root+Vector2(16,0),root-Vector2(16,0),tip+Vector2(-17,32)])
				c.draw_colored_polygon(shard,Color("1c3848"))
				c.draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(-17,32),root-Vector2(16,0)]),Color("306476"))
				c.draw_polyline(shard,Color(tone,0.60),2)
			continue
		if stage==2:
			for j in 2:
				var pillar=mid+dir*(104+53*j)
				var top=284-j*91
				c.rect(pillar-17,top,34,512-top,DUSK)
				c.rect(pillar-11,top,5,495-top,Color("493c60"))
				for z in [top,top+22,482]:
					c.rect(pillar-26,z,52,13,DUSK)
					c.rect(pillar-24,z+2,48,2,BRASS)
				c.star(Vector2(pillar,top-22),12,tone)
			continue
		for tree in 3:
			var center=mid+dir*(154-tree*45)
			var base=505-tree*6
			for j in 6:
				var size=35-3*tree
				var tip=Vector2(center,base-191+tree*49+j*25)
				var spread=size*(0.6+0.08*j)
				c.draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(spread,62),tip+Vector2(-spread,62)]),DUSK)
	c.rect(x,506,w,49,DUSK)
	c.glow(Vector2(mid,392),174,tone,0.39)
	c.draw_set_transform(Vector2(180+mid,521),0,Vector2.ONE*2.65)
	c.folk.actor(c,"guest6",c.t,false,true,0,false,Color("fff4e4"))
	c.scope(180)
	lamp(c,Vector2(mid-95,433),1.58,true,c.t,tone)
	c.label(x,574,w,"守灯人  ·  萤",33,MOON,1,c.serif)
	c.rect(x+44,651,w-88,2,BRASS)
	for i in LIGHT.size():
		lamp(c,Vector2(mid+(i-1)*96,651),0.94,i<done,c.t+i,LIGHT[i])

func draw(c):
	var db=c.db
	var entries=db.s.get("lights",[])
	var done=entries.size()
	var receipt=c.receipt or not db.lantern_order()
	var stage=done-1 if receipt else done
	var order=db.rules.lanterns[stage]
	var mark=db.rules.inscriptions[order.mark]
	var active=db.lantern_goal()!=""
	var hue=LIGHT[stage]
	var chapter=["第一盏","第二盏","第三盏"][stage]
	portrait(c,stage,done)
	c.label(543,125,685,"归灯    /    "+chapter+"    ·    "+("已点亮" if receipt else ("委托进行中" if active else "指名委托")),25,hue)
	c.label(541,194,714,order.title,47,c.BONE,0,c.serif)
	c.btn(1260,78,83,62,"×","close",0,null,38)
	c.rect(542,242,761,2,c.EDGE)
	if receipt:
		var sale=entries.back()
		var lines=order.reply.split("。",false,1)
		c.label(544,298,742,"“"+lines[0]+"。",28,c.BONE)
		c.label(544,359,742,lines[1]+"”",28,c.BONE)
		c.mark_icon(Vector2(575,439),order.mark,hue)
		c.label(619,439,665,sale.title+"    ·    "+mark.name,32,hue)
		c.label(544,511,755,"收到 %d 金     制卡投入 %d 金     净得 %+d 金"%[sale.income,sale.cost,sale.income-sale.cost],27,c.GOLD)
		c.label(544,574,755,"店门旁的灯亮了    ·    %d / %d"%[done,db.rules.lanterns.size()],25,c.SOFT)
		if db.lantern_order():c.btn(542,631,336,78,"下一封信","lantern",0,hue)
		c.btn(947,631,356,78,"回到店铺","home",0,c.GOLD)
		return
	c.paragraph(544,291,757,"“"+order.line,26,c.BONE)
	c.paragraph(544,363,757,order.wish+"”",26,c.BONE)
	c.forge_art._steel(c,Rect2(539,434,769,121),39)
	c.mark_icon(Vector2(585,474),order.mark,hue)
	c.label(625,474,272,mark.name+"  ·  原创卡",28,hue)
	c.label(871,474,405,"估价 + %d 金    ·    当面交付"%db.rules.order_bonus,24,c.GOLD,2)
	var need=[]
	for tag in mark.need:need.append(db.CATS.get(tag,db.TYPES.get(tag,"")))
	var recipe="不同槽位的「%s」和「%s」"%need
	if need[0]==need[1]:recipe="两个槽位各有一个「%s」词条"%need[0]
	c.label(561,520,719,recipe+"    ·    封卡前启用刻印",23,c.SOFT)
	var cards=db.s.cards.filter(db.can_deliver)
	if not active:
		c.label(542,587,767,"普通成交或出征不会换掉这份委托。可随时放弃。",24,c.SOFT)
		c.btn(542,631,297,78,"再想想","close")
		c.btn(861,631,442,78,"接下委托","accept",order.mark,c.GOLD,29)
	elif cards:
		var ix=maxi(0,cards.find(db.get_card(c.selected)))
		var card=cards[ix]
		var income=db.lantern_price(card)
		c.label(544,587,754,"%s    ·    收 %d 金    ·    净得 %+d 金    ·    交付后移除"%[card.title,income,income-card.cost],24,c.BONE)
		if cards.size()>1:c.pager(542,642,218,ix,cards.size(),"delivery_card")
		else:c.btn(542,631,216,78,"放弃委托","decline",order.mark)
		if cards.size()>1:c.btn(1020,94,180,55,"放弃委托","decline",order.mark)
		c.btn(779,631,219,78,"留着","close")
		c.btn(1018,631,285,78,"交付  +%d 金"%income,"offer",card.uid,hue,27)
	else:
		c.label(543,587,760,"只收仓库中的原创卡。已上架或装备的卡需先取回。",24,c.SOFT)
		c.btn(542,631,231,78,"放弃委托","decline",order.mark)
		c.btn(793,631,192,78,"仓库","bag")
		c.btn(1003,631,300,78,"追踪制卡","follow",order.mark,hue,27)
