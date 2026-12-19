from pathlib import Path
p=Path('Codex/outputs/Glimmer/tests')
old=Path('Codex/outputs/Dusk/tests')
s=(old/'run.gd').read_text('utf8')
s=s[:s.index('	var stream=')]+'''	check(d.ids.size()==5 and d.history.is_empty(),"initial five")
	var stream=g.rng.state
	check(g.value(d)>0 and g.rng.state==stream,"appraisal no redraw")
'''+s[s.index('	var bank='):]
s=s.replace('check(g.s.draft.ids[0]==predict,"commit prediction")','check(g.s.draft.history.back().new==g.s.draft.ids[0] and g.s.draft.history.back().old==first,"commit history")')
s=s.replace('g.put(d,0,"fail_exam")\n	check(d.ids.count("")==1,"fail exam")','''bank=g.s.gold
	check(d.ids.count("")==3 and g.free_slot(d,3),"expansion has 3 empty")
	check(g.tx("first",3) and g.s.gold==bank and d.used[3]==0 and d.ids[3]!="","free draw")
	check(not g.tx("first",3),"no free reroll")
	d=g.s.draft
	d.ids=["tech_bro","envenom","steam","ignite","",""]
	g.put(d,0,"fail_exam")
	check(d.ids.count("")==3,"fail exam")''')
s=s.replace('check(g.forecast(g.s.draft,1)==r.forecast(r.s.draft,1),"restore prediction")','check(g.s.random==r.s.random,"restore stream")')
s=s[:s.index('		app.command("next")')]+'''		for i in [0,1,5,6,5,1,7,8,7,1,2,3,4]:
			var a0=app.trail
			if i!=0:
				var door=a0.room.doors.find_key(i)
				check(door!=null,"has door")
				if door==null:break
				# Traverse the actual corridor with the same collision and checkpoint code as live play.
				a0.pos=a0.atlas.ENTRY[door]
				for frame in 240:
					a0.advance(0.02,a0.atlas.DIR[door])
					if a0.pending!="":break
				check(a0.pending==door,"corridor "+str(i))
				app.through(door)
			var battle=app.trail
			check(battle.run.step==i,"step%d"%i)
			if i in [0,3,6,8]:check(battle.mobs.is_empty(),"safe room")
			if battle.mobs:
				check(not battle.travel(battle.room.doors.keys()[0]),"locked door")
				check(not app.db.tx("settle",battle.run,"胜利"),"no early victory")
			for j in 3500:
				battle.advance(0.02,Vector2.RIGHT.rotated(j*0.05))
				if battle.mobs.is_empty() or battle.dead:break
			check(not battle.dead and battle.mobs.is_empty() and battle.cleared,"clear%d"%i)
			if i in [3,6,8]:
				battle.pos=battle.atlas.CENTER
				check(battle.reward("power") and not battle.reward("power"),"reward once")
			if i==6:
				var loaded=Trail.new()
				loaded.boot(app.db)
				loaded.pos=loaded.atlas.CENTER
				check(loaded.cleared and not loaded.reward("cache"),"no double loot on reload")
			if not battle.cleared:break
'''+s[s.index('		app.command("settle"'):]
(p/'run.gd').write_text(s,'utf8')
s=(old/'touch.gd').read_text('utf8').replace('var predicted=app.db.forecast(app.db.s.draft,7)','var previous=app.db.s.draft.ids[7]').replace('==predicted,"preview honored"','!=previous,"overwritten"').replace('1650,315','1080,720').replace('await tap(900,727)','''await tap(1555,85)
	check(app.map_open,"open map")
	await tap(900,640)
	check(not app.map_open,"close map")
	var k=app.trail.room.doors.keys()[0]
	app.trail.pos=app.trail.atlas.ENTRY[k]
	await process_frame
	for j in 240:
		app.trail.advance(0.02,app.trail.atlas.DIR[k])
		if app.trail.pending!="":break
	await process_frame
	await process_frame''').replace('1460,640','1630,658').replace('1537,50','1732,51')
(p/'touch.gd').write_text(s,'utf8')
