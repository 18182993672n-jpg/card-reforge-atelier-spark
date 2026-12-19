extends "res://menus.gd"

var music=AudioStreamPlayer.new()
var sounds=[]
var sounds_at=0
var wait=1.5

var demo=false
var demo_time=0.0
var demo_step=0


func _ready():
	demo="preview" in OS.get_cmdline_user_args() and OS.has_feature("editor")
	db=preload("res://studio.gd").new("" if demo else "user://starlight-v1.")
	codex=db.book.affixes.filter(func(a):return a.active)
	prepare()
	add_child(music)
	music.volume_db=-19
	for i in 8:
		var player=AudioStreamPlayer.new()
		add_child(player)
		sounds.append(player)
	get_tree().auto_accept_quit=false
	get_tree().quit_on_go_back=false
	change_music()
	if demo:db.rng.seed=1701

func change_music():
	if demo or DisplayServer.get_name()=="headless":return
	var track=load("res://audio/bgm_"+("dungeon" if page=="fight" else "shop")+".wav")
	if track!=music.stream:
		music.stream=track
		music.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		music.stream.loop_end=roundi(music.stream.get_length()*music.stream.mix_rate)
		music.play()
	music.stream_paused=db.s.muted or demo
	for player in sounds:
		if db.s.muted:player.stop()

func sound(id):
	if DisplayServer.get_name()=="headless" or db.s.muted or demo or id=="":return
	var player=sounds[sounds_at]
	sounds_at=(sounds_at+1)%sounds.size()
	player.stream=load("res://audio/"+id+".wav")
	player.volume_db=-20 if id in ["attack_shoot","ui_click"] else -12
	player.pitch_scale=randf_range(0.97,1.04)
	player.play()

func say(msg):
	toast=msg
	ttl=2.5

func transact(op,a=0,b=0):
	if not db.tx(op,a,b):
		say(db.error)
		return false
	if db.notice!="":say(db.notice)
	return true

func screen(next):
	page=next
	panel=""
	confirm=""
	drag=-1
	lane.clear()
	stick=Vector2.ZERO
	ttl=0.0
	shake=Vector2.ZERO
	change_music()
	scenery.position=Vector2.ZERO
	scenery.queue_redraw()

func room():
	trail=preload("res://trail.gd").new()
	trail.boot(db)
	screen("fight")

func settle(result):
	var cardname=db.get_card(trail.run.uid).title
	var gold=db.s.gold
	var dust=db.s.dust
	if transact("settle",trail.run,result):
		summary=[{"胜利":"鹿王已败，满载而归","撤退":"提前返航","失败":"冒险受挫"}[result],db.s.gold-gold,db.s.dust-dust,cardname]
		panel="end"
		sound("victory" if result=="胜利" else "defeat")

func back():
	if confirm!="":confirm=""
	elif panel=="end":screen("shop")
	elif panel=="forge" and db.s.draft:confirm="draft"
	elif panel!="":panel=""
	elif page=="fight":panel="pause"
	elif page=="shop":panel="help"
	else:leave_game()

func _exit_tree():
	music.stop()
	music.stream=null
	for sfx in sounds:
		sfx.stop()
		sfx.stream=null

func leave_game():
	if not is_inside_tree():return
	set_process(false)
	set_process_input(false)
	music.stop()
	for player in sounds:player.stop()
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:leave_game()
	if not is_node_ready():return
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:back()
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		drag=-1
		stick=Vector2.ZERO
		if page=="fight" and panel=="" and not demo:panel="pause"

func command(cmd,a=0):
	if cmd!="dash":sound("ui_click")
	match cmd:
		"close":back()
		"title":screen("cover")
		"home":screen("shop")
		"enter":
			if db.s.run:room()
			else:screen("shop")
		"mute":
			if transact("mute"):change_music()
		"help","log","book","pause","forge","gate","bag":
			layer=0
			focus=0
			price=1
			panel=cmd
			if cmd=="gate" and db.group("worn"):selected=db.group("worn")[0].uid
			if cmd=="bag" and db.group("listed"):selected=db.group("listed")[0].uid
		"aid":transact("aid")
		"buy":
			if transact("buy",a):
				focus=0
				flash=0.5
				sound("forge_jackpot")
		"slot":focus=a
		"roll":
			if not db.s.draft:return
			var before=db.value(db.s.draft)
			var previous=db.index.get(db.s.draft.ids[focus],{}).get("name","空槽")
			if transact("roll",focus,int(a is String and a=="danger")):
				if db.s.draft:focus=clampi(focus,0,db.s.draft.ids.size()-1)
				if db.s.draft and db.notice=="":
					var after=db.index.get(db.s.draft.ids[focus],{}).get("name","空槽")
					say("%s → %s    估价 %+d"%[previous,after,db.value(db.s.draft)-before])
				flash=0.55
				sound("forge_roll" if db.s.draft else "forge_break")
		"ask":confirm=a
		"cancel":confirm=""
		"agree":
			var action=confirm
			confirm=""
			match action:
				"risk":command("roll","danger")
				"plate":transact("plate",selected)
				"retreat":settle("撤退")
				"draft":panel=""
		"finish":
			if transact("finish"):
				selected=db.s.cards[0].uid
				panel="bag"
				focus=0
				price=1
				sound("forge_jackpot")
		"choose":
			selected=a
			focus=0
			price=1
		"cards":
			var cards=db.s.cards
			var i=cards.find(db.get_card(selected))
			command("choose",cards[posmod(int(i/5)+a,ceili(cards.size()/5.0))*5].uid)
		"entries":bookpos=posmod(int(bookpos/7)+a,ceili(codex.size()/7.0))*7
		"entry":bookpos=a
		"logs":layer=posmod(layer+a,maxi(1,ceili(db.s.logs.size()/8.0)))
		"price":price=clampi(price+a,0,4)
		"list":
			if transact("list",selected,price):
				panel=""
				wait=0.45
				say("已上架，顾客进店后会查看商品")
		"remove","equip","copy":
			if transact(cmd,selected):
				if cmd=="copy":selected=db.s.cards[0].uid
				if cmd=="equip":say("装备成功，出征结束时消耗")
		"start":
			if transact("start"):room()
		"next":
			if trail.mobs or trail.dead:return
			var q=trail.run.duplicate(true)
			if q.step==1:q.mine=a==1
			if q.step==3:
				q.gold+=int(db.rules.drops.cache)
				q.dust+=2
				if a==2:q.hp=minf(trail.stats.max_hp,q.hp+trail.stats.max_hp*0.5)
				else:q.bonus+=0.5
				sound("chest_open")
			q.step+=1
			if transact("checkpoint",q):room()
		"dash":trail.dash()
		"settle":
			if trail.mode=="boss" and not trail.mobs:settle(a)
	if panel!="":
		drag=-1
		stick=Vector2.ZERO
		lane.clear()
	hot.clear()
	queue_redraw()

func pointer(p,down,id):
	if not down:
		if id==drag:
			drag=-1
			stick=Vector2.ZERO
		return
	for j in range(hot.size()-1,-1,-1):
		var v=hot[j]
		if v[0].has_point(p):
			command(v[1],v[2])
			return
	if panel!="" or confirm!="":return
	if page=="fight" and p.x<1130:
		drag=id
		pad=p-Vector2(180,0)
		stick=Vector2.ZERO
	if page=="shop":lane=nav.path(hero,(p/3).clamp(Vector2(22,55),Vector2(580,243)))

func _input(e):
	if demo:return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:back()
		elif not panel and e.keycode==KEY_SPACE and page=="fight":command("dash")
		elif not panel and e.keycode==KEY_ENTER and page=="cover":command("enter")
		elif not panel and page=="shop" and e.keycode in [KEY_F,KEY_B,KEY_E]:command({KEY_F:"forge",KEY_B:"bag",KEY_E:"gate"}[e.keycode])
	if e is InputEventScreenTouch:pointer(e.position,e.pressed,e.index)
	if e is InputEventScreenDrag and e.index==drag:stick=((e.position-Vector2(180,0)-pad)/60).limit_length()
	if e is InputEventMouse and e.device!=-1:
		mouse=e.position
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:pointer(mouse,e.pressed,100)
		if e is InputEventMouseMotion and drag==100:stick=((mouse-Vector2(180,0)-pad)/60).limit_length()

func axis():
	var v=Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	return (v+stick).limit_length()

func walk_to(a,point):
	a.goal=point
	a.legs=nav.path(a.p,point)

func business(dt):
	var v=axis()
	if v.length()>0:lane.clear()
	var before=hero
	if v.length()>0:
		hero=nav.step(hero,v*86*dt)
		hero.x=minf(hero.x,580)
	elif lane:
		hero=hero.move_toward(lane.front(),85*dt)
		if hero.distance_to(lane.front())<0.001:lane.pop_front()
	var delta=hero-before
	walk=delta.length()>0.01
	if walk:
		if delta.x!=0:face=delta.x<0
		back_view=delta.y<-absf(delta.x)*0.5
	var cfg=db.rules.visitors
	wait-=dt
	if wait<=0 and people.size()<2:
		wait=cfg.interval*(1.25 if db.s.holiday>Time.get_unix_time_from_system() else 1.0)
		var n=(db.s.calls*3+1)%4 if demo else randi_range(0,3)
		if transact("visit",n):
			var a={"kind":["guest4","guest5","guest0","guest2"][n],"id":n,"p":Vector2(602,126),"face":true,"walk":true,"line":"想找"+db.CATS[cfg.likes[n]]+"卡","timer":cfg.browse,"stage":0,"seen":[]}
			walk_to(a,Vector2(187,84))
			people.append(a)
	for a in people.duplicate():
		a.walk=not a.legs.is_empty()
		if a.walk:
			var step=a.legs.front()-a.p
			a.face=step.x<0
			a.back=step.y<-absf(step.x)*0.45
			a.p=a.p.move_toward(a.legs.front(),79*dt)
			if a.p.distance_to(a.legs.front())<0.001:a.legs.pop_front()
			continue
		if a.stage==2:
			people.erase(a)
			continue
		a.back=true
		a.timer-=dt
		if a.timer>0:continue
		if a.stage==0:
			var stock=db.group("listed")
			var candidates=stock.filter(func(c):return c.uid not in a.seen)
			if candidates:
				var c=candidates[0]
				var shelf=Vector2(187,84+64*stock.find(c))
				if a.p.distance_to(shelf)>2:
					walk_to(a,shelf)
					a.timer=0.48
					continue
				a.seen.append(c.uid)
				var previous=db.s.gold
				if transact("browse",c.uid,a.id):
					a.line=db.notice
					if not db.get_card(c.uid):
						sound("coin_sell")
						say(db.PEOPLE[a.id]+" 买下了"+c.title+"    +%d 金币"%(db.s.gold-previous))
					elif candidates.size()>1:
						a.timer=0.55
						continue
			else:a.line="下次再来"
			a.stage=1
			a.timer=1.15
		else:
			a.stage=2
			walk_to(a,Vector2(612,121))


func _process(delta):
	var dt=minf(delta,0.05)
	t+=dt
	ttl-=dt
	flash=maxf(0,flash-dt*2)
	if not panel:
		if page=="shop":business(dt)
		if page=="fight":
			if not trail.dead:trail.tick(dt,axis())
			if trail.dead:settle("失败")
			sound(trail.sound)
			trail.sound=""
			shake=Vector2(randf_range(-4,4),randf_range(-4,4)) if trail.shake>0 else Vector2.ZERO
			scenery.position=shake
	if demo:preview(dt)
	queue_redraw()

func _draw():
	hot.clear()
	scope(0)
	if panel=="forge":
		forge_view()
	else:
		if page=="cover":cover()
		elif page=="shop":store_view()
		else:fight_view()
		if panel:
			scope(0)
			rect(0,0,1800,810,Color("100a10a0"))
			scope(180)
			overlay()
	if confirm:
		scope(0)
		rect(0,0,1800,810,Color("100a10a0"))
		scope(180)
		dialog()
	scope(0)
	if ttl>0 and toast!="":
		frame(574,10,652,64,INK,GOLD)
		label(594,42,612,toast,24,BONE,1)


func preview(dt):
	demo_time+=dt
	if demo_time<0.43:return
	demo_time=0
	var names=["cover","shop","forge","draft","bag","forest","mine","boss","journal","book","help"]
	var key=names[demo_step]
	print("frame ",key)
	var img=get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://../../work/v5/"+key+".png"))
	demo_step+=1
	match key:
		"cover":
			command("enter")
			wait=0

		"shop":command("forge")
		"forge":
			command("buy",8)
			focus=2
		"draft":command("finish")
		"bag":
			command("equip")
			command("start")
			command("next")
		"forest":command("next",1) if not trail.mobs else preview_room(2)
		"mine":preview_room(4)
		"boss":
			settle("撤退")
			screen("shop")
			command("log")
		"journal":command("book")
		"book":command("help")
		"help":get_tree().quit()

func preview_room(i):
	db.s.run.step=i
	db.s.run.mine=i==2
	room()
