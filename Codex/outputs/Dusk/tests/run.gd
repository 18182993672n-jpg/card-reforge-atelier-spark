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
	var stream=g.rng.state
	var predict=g.forecast(d,0)
	check(predict!="" and g.forecast(d,0)==predict and g.rng.state==stream,"read-only forecast")
	var bank=g.s.gold
	var first=d.ids[0]
	check(g.tx("roll",0) and first!=g.s.draft.ids[0] and bank-g.s.gold==6,"roll charge")
	check(g.s.draft.ids[0]==predict,"commit prediction")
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
	g.put(d,0,"fail_exam")
	check(d.ids.count("")==1,"fail exam")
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
	check(g.forecast(g.s.draft,1)==r.forecast(r.s.draft,1),"restore prediction")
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
		app.command("next")
		for i in range(1,5):
			check(app.trail.run.step==i,"step%d"%i)
			for j in 3500:
				if app.trail.mobs.is_empty() or app.trail.dead:break
				app.trail.tick(0.02,Vector2.RIGHT.rotated(j*0.05))
			check(not app.trail.dead and app.trail.mobs.is_empty(),"clear%d"%i)
			if i!=4:app.command("next",1 if i==1 else 3)
		app.command("settle","胜利")
		check(app.db.s.wins==1 and app.db.s.cards.is_empty() and app.db.s.dust>=6 and not app.db.s.run,"win settlement")
	app.free()
	print("CHECKS=",count," FAILED=",problems.size())
	quit(0 if not problems else 1)

