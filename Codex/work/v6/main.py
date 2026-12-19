from pathlib import Path
root=Path('Codex/outputs/Glimmer')
p=root/'main.gd'
s=Path('Codex/outputs/Dusk/main.gd').read_text('utf8')
s=s.replace('user://starlight-v1.','user://glimmer-v1.').replace('func room():','''func through(k):
	var delta=trail.atlas.DIR[k]*trail.atlas.PITCH
	var old_camera=trail.camera-delta
	var point=trail.pos-delta
	if not trail.travel(k):
		if trail.error!="":say(trail.error)
		return
	trail=preload("res://trail.gd").new()
	trail.boot(db)
	trail.pos=point
	trail.camera=old_camera
	hot.clear()
	loot_timer=0
	scenery.queue_redraw()
	sound("ui_open")

func room():''').replace('screen("fight")','screen("fight")\n\tscenery.position=world_origin()').replace('page=next','map_open=false\n\tloot_timer=0\n\tpage=next')
s=s.replace('func back():\n\tif confirm','func back():\n\tif map_open:map_open=false\n\telif confirm')
s=s.replace('if cmd=="gate"', 'if cmd=="forge" and db.s.draft:focus=clampi(db.s.draft.get("last",0),0,db.s.draft.ids.size()-1)\n\t\t\tif cmd=="gate"')
s=s[:s.index('		"roll":')]+'''		"roll","first":
			if not db.s.draft:return
			if transact(cmd,focus,int(a is String and a=="danger")):
				if db.s.draft:
					focus=clampi(focus,0,db.s.draft.ids.size()-1)
					ttl=0
				flash=0.55
				sound("forge_roll" if db.s.draft else "forge_break")
'''+s[s.index('		"ask":'):]
s=s[:s.index('		"next":')]+'''		"map":
			map_open=not map_open
			stick=Vector2.ZERO
			drag=-1
		"reward":
			if trail.reward(a):
				loot_timer=1.85
				loot_text="金币 +%d    星砂 +%d"%[db.rules.drops.cache,db.rules.drops.cache_dust] if a=="cache" else ("已恢复生命" if a=="heal" else "本次出征攻击加成已生效")
				sound("chest_open")
			elif trail.error!="":say(trail.error)
'''+s[s.index('		"dash":'):]
s=s.replace('if panel!="" or confirm!="":return','if panel!="" or confirm!="" or map_open:return').replace('pad=p-Vector2(180,0)','pad=p').replace('e.position-Vector2(180,0)-pad','e.position-pad').replace('mouse-Vector2(180,0)-pad','mouse-pad')
s=s.replace('if e.keycode==KEY_ESCAPE:back()', '''if e.keycode==KEY_ESCAPE:back()
		elif e.keycode==KEY_M and not panel and page=="fight":command("map")
		elif map_open:return''')
s=s.replace('if page=="fight" and panel=="" and not demo:panel="pause"','if page=="fight" and panel=="" and not demo:\n\t\t\tmap_open=false\n\t\t\tpanel="pause"')
s=s.replace('if not panel:\n\t\tif page=="shop"', 'if not panel and not map_open:\n\t\tif page=="shop"')
s=s.replace('if not trail.dead:trail.tick(dt,axis())','''loot_timer-=dt
			if not trail.dead:trail.advance(dt,axis())
			if trail.error!="":
				say(trail.error)
				panel="pause"
			elif trail.pending!="":through(trail.pending)''')
s=s.replace('scenery.position=shake','scenery.position=world_origin()')
s=s.replace('frame(574,10,652,64,INK,GOLD)\n\t\tlabel(594,42,612,toast,24,BONE,1)','''if panel=="forge":
			frame(654,9,392,61,INK,GOLD)
			label(664,39,372,toast,20,BONE,1)
		else:
			frame(574,10,652,64,INK,GOLD)
			label(594,42,612,toast,24,BONE,1)''')
s=s[:s.index('	var names=["cover"')]+'''	var names=["cover","shop","forge","draft","rolled","bag","start","forest","map","mine","cache","boss"]
	var key=names[demo_step]
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../../work/v6/"+key+".png"))
	print(key)
	demo_step+=1
	match key:
		"cover":
			command("enter")
			wait=0
		"shop":command("forge")
		"forge":
			command("buy",8)
			focus=2
		"draft":command("roll")
		"rolled":command("finish")
		"bag":
			command("equip")
			command("start")
		"start":preview_room(1)
		"forest":command("map")
		"map":
			command("map")
			preview_room(5)
		"mine":preview_room(6)
		"cache":preview_room(4)
		"boss":get_tree().quit()

func preview_room(i):
	db.s.run.step=i
	db.s.run.entrance="S"
	room()
'''
p.write_text(s,'utf8')
p=root/'studio.gd'
s=p.read_text('utf8').replace('d.history.append({','d.last=mini(arg,d.ids.size()-1)\n\t\t\td.history.append({')
p.write_text(s,'utf8')
p=root/'menus.gd'
s=p.read_text('utf8').replace('点左侧柜台买卡。每槽可安全重铸三次，刷新后，预览词条会直接覆盖旧词条。','点柜台选白卡。重铸会立即随机替换本槽，三次安全机会用完后有碎卡风险。').replace('装备一张卡，点左上蓝门出发。自动瞄准，拖动移动，点闪避躲开红圈。','走过箭头指向的门，清怪后开门。掩体能挡弹，点右上地图或按 M 暂停看路线。').replace('第 %d 间     ·     %s"%[trail.run.step+1','%s     ·     %s"%[trail.room.title')
s=s.replace('forge_art.show_ui(self,d,db.forecast(d,focus))','forge_art.show_ui(self,d)').replace('db.s.gold<30','db.s.gold<db.rules.blanks["3"]').replace('var risk=roundi(db.rules.risk[db.s.draft.used[focus]-3]*100)','var risk=roundi(db.risk(db.s.draft.used[focus])*100)').replace('只返还 1 星砂。"%[db.fee(focus),risk]','只返还 %d 星砂。"%[db.fee(focus),risk,db.rules.shard]')
p.write_text(s,'utf8')
