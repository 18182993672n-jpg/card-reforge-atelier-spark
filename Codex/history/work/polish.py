from pathlib import Path
root=Path('outputs/Ember')
def patch(name,*pairs):
 p=root/name
 s=p.read_text(encoding='utf8')
 for a,b in pairs:
  assert a in s,a
  s=s.replace(a,b)
 p.write_text(s,encoding='utf8')
patch("studio.gd",("var c=get_card(arg)","var c=get_card(arg) if arg is int else {}"),('if c.price>budget or rng.randf()>cfg.chances[c.level]+(0.26 if liked else 0.0):','''var special=matches_order(c)
			if c.price>budget or rng.randf()>cfg.chances[c.level]+(0.26 if liked else 0.0)+(0.25 if special else 0.0):'''),('s.gold+=c.price\n			s.sales+=c.price','''var income=c.price+(int(rules.order_bonus) if special else 0)
			s.gold+=income
			s.sales+=income'''),('notice="成交  +%d"%c.price','notice="成交  +%d"%income'),('func amount(c,level):','''func request_type():
	return rules.orders[s.sold%rules.orders.size()]

func matches_order(c):
	return c.ids.any(func(id):return id!="" and index[id].category==request_type())

func amount(c,level):'''),('while extra!="" and index[extra].category=="meta":','if extra!="" and index[extra].category=="meta":'))
patch("data/rules.json",('"capital":240','"order_bonus":24,"orders":["effect","mechanic","stat","fun","meta"],"capital":240'))
patch("art/actors.gd",('func _guest(index: int) -> void:', '''	# Gold hat pin, a waving white plume and engraved cloak clasp.
	var plume = _wave
	_s([-10,-34,-15,-39,-15+plume,-46,-18+plume,-50,-11+plume,-48,-8,-44,-8,-40,-6,-36],"21162c")
	_s([-10,-36,-14,-40,-14+plume,-46,-16+plume,-49,-11+plume,-47,-9,-43,-9,-39,-7,-36],"b3b4d5")
	_s([-10,-38,-12+plume,-45,-15+plume,-48,-11+plume,-46,-9,-42,-9,-40,-7,-37],"ffefd1")
	_dots("ffffff",[-13+plume,-46,-12+plume,-45,-11,-43,-10,-41])
	_s([-11,-36,-8,-39,-5,-36,-8,-33],"513443")
	_s([-10,-36,-8,-38,-6,-36,-8,-34],"f9bb55")
	_r(-9,-37,2,2,"5bc4d9")
	_r(-8,-37,1,1,"fffce6")
	_r(-5,-28,2,3,"804638")
	_r(-9,-29,1,3,"a66144")
	_r(2,-29,4,5,"391c2b")
	_r(3,-27,2,3,"9a4d32")
	_r(3,-25,2,1,"f8af47")
	_r(3,-29,2,2,"fffee1")
	_r(5,-27,1,1,"fff7ce")
	_r(6,-24,3,1,"ed9281")
	_s([-11,-18,-7,-20,-3,-17,-5,-14,-10,-14],"47314a")
	_r(-9,-18,4,3,"db9250")
	_r(-8,-18,2,2,"fff0a3")
	_r(-13-_wave,-9,4,1,"edb758")
	_r(-4,-10,1,2,"d0944c")

func _guest(index: int) -> void:'''))
patch("ink.gd",('var hero=Vector2(210,188)','var hero=Vector2(187,193)'),('shop.paint(self,t,stock)','''for p in [Vector2(151,67),Vector2(371,67),Vector2(119,113)]:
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
	shop.paint(self,t,stock)'''),('var names=["制卡台"', '''frame(445,18,472,62,INK)
	label(459,49,444,"委托   ·   售出%s卡    额外 +%d 金币"%[db.CATS[db.request_type()],int(db.rules.order_bonus)],24,GOLD,1)
	var names=["制卡台"'''),('var p=m.p-Vector2(15,76 if m.kind=="stag" else 35)','var p=m.p-Vector2(15,76 if m.kind=="stag" else 35)\n		p.y=maxf(p.y,34)'),('if m.flash>0:star(m.p-Vector2(0,13),m.flash*105,BONE)','''if m.flash>0:
			star(m.p-Vector2(0,13),m.flash*105,BONE)
			for i in 8:
				var ray=Vector2.RIGHT.rotated(i*0.785+0.3)
				var at=m.p-Vector2(0,13)+ray*(28-140*m.flash)
				draw_line(at,at+ray*45*m.flash,GOLD if i%2 else JADE,1.5)'''),('shadow(a.pos,13)','''if a.dash_time>0:
		for i in 6:
			var pt=a.pos-Vector2(0,14)-a.direction*i*9
			draw_circle(pt,12-i,Color(JADE,0.36-0.05*i))
	shadow(a.pos,13)'''),('var origin=pad if drag>=0','''for m in a.mobs:
		if m.kind=="stag":
			frame(457,91,526,44,INK)
			label(471,113,95,"鹿王",22,GOLD)
			rect(571,108,387,11,Color("643045"))
			rect(571,108,387*clampf(m.hp/m.total,0,1),11,PINK)
	var origin=pad if drag>=0'''),('grove.paint(self,q.mine,t,a.mobs.is_empty())','''grove.paint(self,q.mine,t,a.mobs.is_empty())
	for i in 6:
		var shaft=Vector2(55+i*83+sin(t/3+i)*8,31)
		var tint=Color("b188ff0b") if q.mine else Color("cbffb90a")
		draw_colored_polygon(PackedVector2Array([shaft,shaft+Vector2(15,0),shaft+Vector2(-28,135),shaft+Vector2(-74,135)]),tint)
	for i in 24:
		var pt=Vector2(33+posmod(i*127,414)+sin(t*0.6+i)*8,239-fmod(i*83.4+t*5,185.0))
		var hue=VIOLET if q.mine else GOLD
		glow(pt,6,hue,0.24)
		star(pt,1.4,Color(hue,0.5+sin(t*2+i)*0.45))'''),('scenery.show_behind_parent=true','scenery.show_behind_parent=true'),('星灯制卡屋",118','星灯制卡屋",110'),('rect(40,42,195*clampf(q.hp/a.stats.max_hp','rect(40,42,195*clampf(float(q.hp)/a.stats.max_hp'))
patch("menus.gd",('var k=[3,5,8].find(c.base)','''var k=[3,5,8].find(c.base)
	label(442,101,438,"委托  ·  %s卡 +%d 金币  %s"%[db.CATS[db.request_type()],int(db.rules.order_bonus),"已满足" if db.matches_order(c) else ""],23,JADE if db.matches_order(c) else SOFT,1)'''),('var rows=7','var rows=8'),('var y=232+j*70','var y=230+j*62'),('frame(x,y,w,62','frame(x,y,w,57'),('hit(x,y,w,62','hit(x,y,w,57'),('7 if start==0','8 if start==0'),('var locked=false',''))
patch("main.gd",('var cooldown=0.0',''),('if transact("browse",c.uid,a.id):','var previous=db.s.gold\n				if transact("browse",c.uid,a.id):'),('"    +%d 金币"%c.price','"    +%d 金币"%(db.s.gold-previous)'),('scenery.queue_redraw()','scenery.position=Vector2.ZERO\n	scenery.queue_redraw()'),('if cmd!="dash":sound','if cmd!="dash":sound'))
patch('project.godot',('[application_extra]','[input_devices]\npointing/emulate_mouse_from_touch=false'))
