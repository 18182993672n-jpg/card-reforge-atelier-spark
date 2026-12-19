exec(open("work/polish.py",encoding="utf8").read().split('patch("studio.gd"')[0])
patch("main.gd",('func change_music():','func change_music():\n	if DisplayServer.get_name()=="headless":return'),('if db.s.muted or demo or id=="":return','if DisplayServer.get_name()=="headless" or db.s.muted or demo or id=="":return'),('func _notification(what):','''func _exit_tree():
	music.stop()
	music.stream=null
	for sfx in sounds:
		sfx.stop()
		sfx.stream=null

func _notification(what):'''),('var n=randi_range(0,3)','var n=(db.s.calls*3+1)%4 if demo else randi_range(0,3)'),('if not panel and page=="shop" and e.keycode', 'if not panel and page=="shop" and e.keycode'),('if transact("roll",focus,int(a=="danger")):', '''var before=db.value(db.s.draft)
			var previous=db.index.get(db.s.draft.ids[focus],{}).get("name","空槽")
			if transact("roll",focus,int(a=="danger")):
				if db.s.draft and db.notice=="":
					var after=db.index.get(db.s.draft.ids[focus],{}).get("name","空槽")
					say("%s → %s    估价 %+d"%[previous,after,db.value(db.s.draft)-before])'''),('if panel!="":\n		drag=-1','if panel!="":\n		drag=-1'),('if panel!="" or confirm!="":return','if panel!="" or confirm!="":return'),('var names=["cover","shop","forge","draft","bag","forest","mine","boss"]','var names=["cover","shop","forge","draft","bag","forest","mine","boss","journal","book","help"]'),('"boss":get_tree().quit()', '''"boss":
			settle("撤退")
			screen("shop")
			command("log")
		"journal":command("book")
		"book":command("help")
		"help":get_tree().quit()'''))
patch("trail.gd",('var pending=""','var blooms=[]\nvar enraged=false\nvar blossom_timer=0.0'),('var x=rng.randi_range(105,165)\n		var y=rng.randi_range(117,144)\n		boxes=[Rect2(x-15,y-13,30,26),Rect2(465-x,251-y,30,26)]','''var x=rng.randi_range(98,171)
		var y=rng.randi_range(124,151)
		var pattern=rng.randi_range(0,2)
		boxes=[Rect2(x-15,y-13,30,26),Rect2(465-x,266-y,30,26)]
		if pattern==1:
			boxes[1].position.y=y-13
			boxes.append(Rect2(225,164,30,26))
		elif pattern==2:
			boxes=[Rect2(122,154,30,26),Rect2(328,154,30,26),Rect2(225,108,30,26)]'''),('var b=boxes[0] if m.p.x<240 else boxes[1]','''if boxes.is_empty():return
			var b=boxes[0]
			for other in boxes:
				if other.get_center().distance_to(m.p)<b.get_center().distance_to(m.p):b=other'''),('if m.hp<=0 or m.ice>0:return','if m.hp<=0 or m.ice>0:return'),('var ranged=boss or m.kind in ["shroom","bat"]','''if boss and m.hp<=m.total*0.5:
		if not enraged:
			enraged=true
			pop(m.p,"花雨","ffbfac")
		blossom_timer-=dt
		if blossom_timer<=0:
			blossom_timer=2.95
			for j in 3:
				var center=pos if j==0 else Vector2(rng.randi_range(85,395),rng.randi_range(92,211))
				blooms.append({"p":center,"time":1.1+0.18*j})
	var ranged=boss or m.kind in ["shroom","bat"]'''),('var nearest=null','''for zone in blooms.duplicate():
		zone.time-=dt
		if zone.time<=0:
			if pos.distance_to(zone.p)<=34:hurt(18)
			blooms.erase(zone)
			pop(zone.p,"✦","ffacac")
	var nearest=null'''),('if mobs.is_empty():shots.clear()','if mobs.is_empty():\n		shots.clear()\n		blooms.clear()'),('if m.kind=="stag" else 1.0','if m.kind=="stag" else 1.0') if False else ('if kind=="stag" else Vector2','if kind=="stag" else Vector2'))
patch("ink.gd",('for m in a.mobs:\n		shadow(m.p','''for zone in a.blooms:
		draw_circle(zone.p,34,Color("f03f612f"))
		draw_arc(zone.p,34,0,TAU,40,PINK,1)
		draw_arc(zone.p,34*clampf(zone.time/1.46,0,1),0,TAU,40,GOLD,1.5)
		for j in 8:star(zone.p+Vector2.RIGHT.rotated(t*2+j*TAU/8)*27,3,PINK)
	for m in a.mobs:
		shadow(m.p'''),('rect(p.x,p.y,30,4,INK)\n		rect(p.x+1,p.y+1,28*m.hp/m.total,2,PINK)','''if m.kind!="stag":
			rect(p.x,p.y,30,4,INK)
			rect(p.x+1,p.y+1,28*m.hp/m.total,2,PINK)'''),('label(471,113,95,"鹿王",22,GOLD)','label(471,113,95,"花雨" if a.enraged else "鹿王",22,PINK if a.enraged else GOLD)'),('if a.mobs.is_empty():\n		match a.mode:', '''if a.mobs.is_empty():
		if a.mode=="start":
			frame(373,243,694,100,INK,GOLD)
			label(394,274,652,"已装备  ·  "+db.get_card(q.uid).title,27,GOLD,1)
			label(396,311,648,"自动攻击，拖动走位。红色预警出现时闪避。",22,BONE,1)
		if a.mode=="cache":
			frame(487,467,466,63,INK)
			label(499,498,442,"宝箱   +35 金币   +2 星砂   ·   再选一项",22,GOLD,1)
		match a.mode:'''),('if a.suppress>0:hint=', 'if a.enraged:hint="鹿王召唤花雨，躲开预警圈"\n		if a.suppress>0:hint='),('var p=f.p*3-Vector2(77,95+(0.58-f.ttl)*135)','var p=f.p*3-Vector2(77,95+(0.58-f.ttl)*135)\n		p.y=maxf(p.y,166)'))
patch("studio.gd",('var line=change(op,arg,num)','var line=change(op,arg,num)'),('if not s.run or arg.uid!=s.run.uid:return fail("已经结算")','''if not s.run or arg.uid!=s.run.uid or arg.step!=s.run.step:return fail("已经结算")
			if n not in ["胜利","撤退","失败"] or (n=="胜利" and s.run.step!=4):return fail("尚未到达终点")'''),('if not s.run or arg.uid!=s.run.uid or arg.step!=s.run.step+1','if not s.run or arg.uid!=s.run.uid or arg.step>4 or arg.step!=s.run.step+1'))
patch("menus.gd",('var last=0',''),('label(115,','label(115,') if False else ('label(114,545','label(114,545'))
