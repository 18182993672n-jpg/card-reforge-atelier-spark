extends SceneTree

const Studio=preload("res://studio.gd")
const Trail=preload("res://trail.gd")
var count=0
var problems=[]
func check(ok,what):
	count+=1
	if not ok:
		problems.append(what)
		printerr("FAIL ",what)

func _init():
	call_deferred("all")

func all():
	var shop=Studio.new()
	shop.rng.seed=91
	check(not shop.tx("upgrade",0),"locked rank")
	shop.s.sold=1
	check(shop.tx("upgrade",0) and shop.s.gold==180 and not shop.tx("upgrade",0),"upgrade once")
	shop.tx("buy",3)
	check(shop.fee(0)==3 and shop.tx("roll",0) and shop.fee(1)==6,"once per blank")
	shop.s.draft.ids=["ignite","all_in","tech_bro","","",""]
	shop.s.draft.used=[1,0,0,0,0,0]
	check(shop.tx("first",3),"grant bonus draw")
	shop.s.draft.ids[3]=""
	check(not shop.free_slot(shop.s.draft,3),"no repeated free draw after erase")
	shop.tx("finish")
	var item=shop.s.cards[0]
	item.ids=["handsome_designer","ignite","envenom","steam","ice_ice_ice","electric_spark","blizzard","all_in"]
	item.base=8
	item.erase("frozen_value")
	var random_before=shop.rng.state
	check(shop.quote(item,4).chance==0 and not shop.tx("list",1,4) and random_before==shop.rng.state,"unaffordable listing")
	shop.s.gold=1000
	shop.s.dust=8
	shop.s.sold=5
	shop.s.wins=2
	check(shop.tx("upgrade",1) and shop.tx("upgrade",2) and shop.s.dust==1 and not shop.tx("upgrade",3),"tier costs")
	shop.tx("equip",1)
	shop.tx("start")
	shop.s.run.step=1
	for size in [3,5,8]:
		shop.s.cards[0].base=size
		shop.s.cards[0].ids=["","",""]
		var arena=Trail.new()
		arena.boot(shop)
		arena.room.boxes=[]
		arena.stats.crit_rate=0
		arena.mobs[0].hp=500
		check(arena.ward_max==16 and arena.fan_time==5,"guild battle perks")
		arena.cooldown=4
		arena.dash()
		check(arena.cooldown==(3 if size==3 else 4),"dash style")
		for j in 8:arena.impact(arena.mobs[0],10)
		check(arena.shots.size()==(2 if size==5 else 0),"echo style")
		check(arena.chain==(5 if size==8 else 0),"focus style cap")
		if size==8:
			arena.impact(arena.mobs[1],10)
			check(arena.chain==0,"switch target resets")
	shop.s.run.step=4
	var boss_room=Trail.new()
	boss_room.boot(shop)
	var deer=boss_room.mobs[0]
	boss_room.proc(deer,"ice")
	deer.ice=0
	boss_room.age=1
	boss_room.proc(deer,"ice")
	check(deer.ice==0,"boss control immunity")
	var ng=Studio.new()
	ng.rng.seed=74
	ng.tx("buy",3)
	ng.tx("finish")
	ng.tx("equip",1)
	check(not ng.tx("start",1),"night needs victory")
	ng.s.wins=1
	check(ng.tx("start",1) and ng.s.run.night,"night selected")
	ng.s.run.step=4
	var nd=Trail.new()
	nd.boot(ng)
	check(nd.mobs.size()==1 and nd.mobs[0].total>ng.rules.monster.stag[0],"night single boss")
	ng.s.run.cleared=[4]
	ng.s.cards[0].ids=[]
	var ngold=ng.s.gold
	check(ng.tx("settle",ng.s.run,"胜利") and ng.s.gold-ngold==180 and ng.s.dust==3,"night bonus")
	var nav=preload("res://art/route.gd").new()
	for dest in [Vector2(187,84),Vector2(187,148),Vector2(187,212),Vector2(46,161)]:
		var last=Vector2(610,126)
		var points=nav.path(last,dest)
		var safe=not points.is_empty()
		for pt in points:
			for j in range(1,65):
				if not nav.legal(last.lerp(pt,j/64.0)):safe=false
			last=pt
		check(safe and last.distance_to(dest)<0.1,"merchant route "+str(dest))
	var g=Studio.new()
	g.rng.seed=32
	g.s.random=g.rng.state
	var old=g.s.duplicate(true)
	check(not g.tx("buy",4) and g.s==old,"bad spec rollback")
	check(g.tx("buy",5),"start draft")
	var d=g.s.draft
	check(d.ids.size()==5 and d.history.is_empty(),"initial five")
	var stream=g.rng.state
	check(g.value(d)>0 and g.rng.state==stream,"appraisal no redraw")
	var bank=g.s.gold
	var first=d.ids[0]
	check(g.tx("roll",0) and first!=g.s.draft.ids[0] and bank-g.s.gold==6,"roll charge")
	check(g.s.draft.history.back().new==g.s.draft.ids[0] and g.s.draft.history.back().old==first,"commit history")
	check(g.tx("finish") and not g.tx("finish"),"one finish")
	check(g.tx("list",1,0) and not g.tx("equip",1),"exclusive")
	check(g.tx("remove",1) and g.tx("equip",1) and not g.tx("list",1,0),"equip")
	check(g.tx("remove",1),"remove")
	g.s.cards[0].ids=["ignite"]
	g.tx("list",1,0)
	bank=g.s.gold
	var listed=g.s.cards[0].price
	check(g.tx("browse",1,0) and g.s.gold==bank+listed+24,"commission")
	check(not g.tx("browse",1,0) and g.s.sold==1,"sale once")
	g.tx("buy",3)
	d=g.s.draft
	d.ids=["ignite","envenom","steam"]
	g.put(d,0,"tech_bro")
	check(d.ids.size()==6 and d.used.size()==6,"tech")
	bank=g.s.gold
	check(d.ids.count("")==3 and g.free_slot(d,3),"expansion has 3 empty")
	check(g.tx("first",3) and g.s.gold==bank and d.used[3]==0 and d.ids[3]!="","free draw")
	check(not g.tx("first",3),"no free reroll")
	d=g.s.draft
	d.ids=["tech_bro","envenom","steam","ignite","",""]
	g.put(d,0,"fail_exam")
	check(d.ids.count("")==3,"fail exam")
	g.put(d,0,"retake_course")
	check(d.ids.count("")==5 and d.tax==2 and g.fee(1)==12,"retake")
	g.s.gold=0
	g.put(d,1,"blind_date")
	check(g.s.bad,"date")
	g.put(d,2,"short_holiday")
	check(g.s.holiday>Time.get_unix_time_from_system(),"holiday")
	check(not g.tx("roll",1) and g.s.gold==0,"insufficient funds")
	g.s.gold=500
	g.s.draft.used[0]=3
	check(not g.tx("roll",0) and g.s.gold==500,"danger guard")
	g.rules.risk[0]=1.0
	check(g.tx("roll",0,1) and not g.s.draft,"shatter")
	g.s.dust=12
	g.tx("buy",3)
	g.tx("finish")
	var uid=g.s.cards[0].uid
	check(g.tx("plate",uid),"plate")
	for i in 6:check(g.tx("copy",uid),"copy%d"%i)
	check(not g.tx("copy",uid) and not g.tx("list",g.s.cards[0].uid,0) and not g.tx("plate",g.s.cards[0].uid),"replica limits")
	var dat=[0,0,0]
	var eligible={"ids":[]}
	for i in 30000:
		var id=g.roll(eligible)
		dat[["positive","negative","chaos"].find(g.index[id].polarity)]+=1
	for i in 3:check(absf(dat[i]/30000.0-[0.5,0.2,0.3][i])<0.015,"weight%d"%i)
	print("30000 draws ",dat)
	var path="user://qa-%d."%Time.get_ticks_usec()
	g=Studio.new(path)
	g.rng.seed=30
	g.tx("buy",5)
	var r=Studio.new(path)
	check(r.s==g.s,"draft restore")
	check(g.s.random==r.s.random,"restore stream")
	r.tx("roll",1)
	var recovered=Studio.new(path)
	check(recovered.s==r.s,"roll restore")
	var file=FileAccess.open(path+str(r.s.rev%2),FileAccess.WRITE)
	file.store_string("broken")
	file.close()
	check(Studio.new(path).s==g.s,"corrupt save recovery")
	for i in 2:DirAccess.remove_absolute(ProjectSettings.globalize_path(path+str(i)))
	var failed=Studio.new("user://missing-%d/no/save"%Time.get_ticks_usec())
	check(not failed.tx("buy",3) and failed.s.gold==240 and not failed.s.draft,"failed write rollback")
	g=Studio.new()
	g.rng.seed=9283
	g.tx("buy",3)
	g.tx("finish")
	g.tx("equip",1)
	g.tx("start")
	g.s.run.step=1
	g.s.run.seen=[0,1]
	g.s.run.cleared=[0]
	var all_ids=[]
	for a in g.book.affixes:
		if a.active:
			all_ids.append(a.id)
			g.s.cards[0].ids=[a.id]
			var test=Trail.new()
			test.boot(g)
			for i in 160:
				if test.dead or not test.mobs:break
				test.tick(0.025,Vector2.ZERO)
			check(is_finite(test.run.hp) and test.trace.size()>0,"affix smoke "+a.id)
	print("active affixes ",all_ids.size())
	g.s.cards[0].ids=["electric_spark","forest_arson","all_in","electric_shock"]
	var a=Trail.new()
	a.boot(g)
	var m=a.mobs[0]
	a.impact(m,2)
	check(m.lock>0 and m.burn==0 and m.shock==0,"spark reaction")
	a.proc(m,"ice")
	a.proc(m,"poison")
	check(m.ice==2 and m.slow==7 and m.poison==5,"ice poison")
	var doubles=Trail.new()
	doubles.boot(g)
	check(doubles.boxes==a.boxes and doubles.mobs[0].p==a.mobs[0].p,"seed")
	check(not g.tx("buy",5) and g.tx("settle",a.run,"撤退") and not g.tx("settle",a.run,"撤退") and g.s.cards.is_empty(),"expedition lock + retire")
	check(g.volley_size(["","",""])==2 and g.volley_size(["a","b","c"])==5 and g.volley_size(["x","x","x","x","x"])==6,"filled slot scaling")
	var sim=Studio.new()
	sim.rng.seed=37
	sim.tx("buy",3)
	sim.tx("finish")
	sim.s.cards[0].ids=["","",""]
	sim.tx("equip",1)
	sim.tx("start")
	sim.s.run.step=4
	sim.s.run.seen=[0,4]
	var test=Trail.new()
	test.boot(sim)
	test.stats.evasion=0
	var hp=test.run.hp
	test.hurt(16)
	check(test.ward==0 and test.run.hp==hp-4,"ward overflow")
	test.grace=10
	for i in 120:test.tick(0.02,Vector2.ZERO)
	check(test.ward==0,"ward delay")
	for i in 150:test.tick(0.02,Vector2.ZERO)
	check(test.ward==12,"ward recovery cap")
	test.pos=Vector2(70,150)
	test.room.boxes=[Rect2(112,40,20,190)]
	check(not test.burst() and test.cooldown==0,"blocked volley costs nothing")
	test.room.boxes=[]
	check(test.burst() and not test.burst(),"cooldown")
	test.grace=0
	test.delay=10
	for i in 35:test.tick(0.02,Vector2.ZERO)
	check(test.hits==2 and test.volley==0,"volley actual hits")
	sim.s.run.step=8
	sim.s.run.seen.append(8)
	var altar=Trail.new()
	altar.boot(sim)
	altar.pos=altar.atlas.CENTER
	altar.advance(0.02,Vector2.ZERO)
	var old_run=sim.s.run.duplicate(true)
	check(not altar.reward(3) and sim.s.run==old_run,"invalid boon rejected")
	sim.file="user://missing-%d/no/save"%Time.get_ticks_usec()
	check(not altar.reward(2) and sim.s.run==old_run and not altar.wind,"boon rollback")
	sim.file=""
	check(altar.reward(2) and altar.wind and altar.dash_cd<altar.cfg.dash and not altar.reward(2),"wind dash once")
	var app=preload("res://main.gd").new()
	root.add_child(app)
	app.db=Studio.new()
	app.db.s.muted=true
	app.db.rng.seed=452
	app.command("enter")
	app.command("forge")
	app.command("buy",3)
	app.command("finish")
	app.price=0
	app.command("list")
	for i in 340:app.business(0.03)
	check(app.db.s.sold==1 and app.db.s.cards.size()==0,"walking customer")
	app.command("forge")
	app.command("buy",8)
	app.db.s.draft.ids=["ignite","all_in","pos_stat_atk_100","pos_stat_lifesteal_100","pos_stat_aspd_200","pos_stat_dr_80","envenom","ice_ice_ice"]
	for id in app.db.s.draft.ids:check(id in g.index,"test id "+id)
	if not problems:
		app.command("finish")
		app.command("equip")
		app.command("start")
		for i in [0,1,5,6,5,1,7,8,7,1,2,3,4]:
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
				check(battle.reward("power" if i==3 else 0) and not battle.reward("power" if i==3 else 0),"reward once")
			if i==6:
				var loaded=Trail.new()
				loaded.boot(app.db)
				loaded.pos=loaded.atlas.CENTER
				check(loaded.cleared and loaded.fan_size==loaded.db.volley_size(loaded.ids)+2 and not loaded.reward(0),"no double loot on reload")
			if not battle.cleared:break
		app.command("settle","胜利")
		check(app.db.s.wins==1 and app.db.s.cards.is_empty() and app.db.s.dust>=6 and not app.db.s.run,"win settlement")
	app.free()
	print("CHECKS=",count," FAILED=",problems.size())
	quit(0 if not problems else 1)

