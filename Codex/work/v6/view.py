from pathlib import Path
p=Path('Codex/outputs/Glimmer/ink.gd')
s=Path('Codex/outputs/Dusk/ink.gd').read_text('utf8')
s=s.replace('var grove=preload("res://art/grove.gd").new()', '''var ruins=preload("res://art/ruins.gd").new()
var portals=preload("res://art/portals.gd").new()
var dial=preload("res://art/dial.gd").new()
const ZOOM=3.26
var map_open=false
var cut=0.0
var loot_text=""
var loot_timer=0.0''')
s=s[:s.index('		scenery.draw_set_transform(Vector2(180,0)')]+'''		var graph=trail.atlas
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

'''+s[s.index('func scope'):]
s=s[:s.index('func fight_view():')]+'''func world_origin():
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
	var unit=68 if map_open else 26
	var center=Vector2(900,376) if map_open else Vector2(1555,107)
	if map_open:
		hot.clear()
		rect(0,0,1800,810,Color("070511b0"))
		forge_art._steel(self,Rect2(493,96,814,609),9)
		label(548,151,704,"星灯遗迹    ·    探索地图",31,GOLD,1,serif)
		label(538,621,724,"蓝色：战斗    紫色：矿坑    绿色：泉水    金色：宝箱    红色：鹿王",20,BONE,1)
		label(545,667,710,"亮框为当前位置，暗色为已清理房间    ·    点任意处继续",19,SOFT,1)
		hit(0,0,1800,810,"map")
	else:
		forge_art._fill(self,Rect2(1438,18,234,180),10,Color("100f1cd6"))
		forge_art._rim(self,Rect2(1438,18,234,180),10,Color("9a7049"),2)
		hit(1438,18,234,180,"map")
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
'''+s[s.index('	for zone in a.blooms:'):]
s=s.replace('if m.kind in ["shroom","bat","stag","snake"]:', 'if m.kind in a.cfg.ranged:').replace('draw_line(m.p,m.aim,Color("ff755daa"),2)','draw_line(m.p-Vector2(0,10),m.aim-Vector2(0,10),Color("ff755daa"),1.3)')
s=s.replace('beast.actor(self,m.kind,m.p,t,m.moving,m.p.x>a.pos.x,m.warn*1.7)','''var z=0.85 if m.kind=="stag" else 0.71
		draw_set_transform((cam+m.p*ZOOM).round(),0,Vector2.ONE*ZOOM*z)
		beast.actor(self,m.kind,Vector2.ZERO,t,m.moving,m.p.x>a.pos.x,m.warn*1.7)
		draw_set_transform(cam,0,Vector2.ONE*ZOOM)''').replace('else 47)','else 36)')
s=s.replace('draw_set_transform(shake+Vector2(180,0)+a.pos*3,0,Vector2.ONE*2.48)','draw_set_transform((cam+a.pos*ZOOM).round(),0,Vector2.ONE*1.94)').replace('draw_set_transform(shake+Vector2(180,0),0,Vector2.ONE*3)','draw_set_transform(cam,0,Vector2.ONE*ZOOM)')
s=s[:s.index('		draw_circle(p,7,Color(JADE')]+'''		var tint=JADE if good else Color("ff665c")
		var dir=b.p.direction_to(b.target.p) if good else b.v.normalized()
		glow(p,10,tint,0.60)
		draw_line(p-dir*12,p,Color(tint,0.45),2.6)
		draw_circle(p,4.2,Color("361a29"))
		draw_circle(p,3.5,tint)
		draw_circle(p,1.8,Color("fff8c6"))
	scope(0)
	for f in a.fx:
		var pt=f.p*ZOOM+cam-Vector2(76,81+(0.58-f.ttl)*116)
		label(pt.x,maxf(pt.y,107),152,f.label,29,f.color,1)
	if a.cleared and a.mode!="boss":
		for k in rel.doors:
			var next=rel.doors[k]
			var node=a.atlas.rooms[next]
			var p=cam+(a.atlas.ENTRY[k]+a.atlas.DIR[k]*50)*ZOOM
			p=p.clamp(Vector2(119,111),Vector2(1681,746))
			if k=="N":p.y=maxf(p.y,124)
			if k=="W" or k=="E":p.y-=58
			if p.distance_to(cam+a.pos*ZOOM)<85:continue
			var name=node.title if next not in q.cleared else "返回 · "+node.title
			frame(p.x-98,p.y-22,196,44,Color("1a161df2"),tone(node))
			label(p.x-90,p.y,180,name,20,tone(node),1)
	dial.life(self,q.hp,a.stats.max_hp,q.gold,q.dust)
	if a.mode=="boss" and a.mobs:
		dial.boss(self,a.mobs[0].hp,a.mobs[0].total,a.enraged)
	else:
		var sub="探索 %d / %d"%[q.seen.size(),a.atlas.rooms.size()]
		if a.mobs:sub="剩余 %d"%a.mobs.size()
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
	elif a.mode=="start":hint="沿发光箭头穿过连廊    ·    右上角可看地图"
	elif a.mode in ["cache","shrine"] and q.step not in q.claimed:
		if not near:hint="靠近房间中央的"+("宝箱" if a.mode=="cache" else "神龛")
		elif a.mode=="cache":btn(705,690,390,82,"开启宝箱","reward","cache",GOLD)
		else:
			btn(510,690,365,82,"泉水   恢复 %d%%"%roundi(db.rules.drops.health*100),"reward","heal",JADE)
			btn(925,690,365,82,"星火   攻击 +%d%%"%roundi(db.rules.drops.power*100),"reward","power",GOLD)
	elif a.enraged:hint="花雨将至，避开地面红圈"
	elif a.mobs and a.age<3.5:hint="掩体可挡弹    ·    自动攻击视野内的敌人"
	elif a.flash_clear>0:hint="房间已清理    ·    选择出口继续探索"
	if hint!="" and a.pos.y*ZOOM+cam.y<674:
		frame(607,723,586,56,INK)
		label(627,751,546,hint,21,BONE,1)
	mini_map(a)
'''
p.write_text(s,'utf8')
