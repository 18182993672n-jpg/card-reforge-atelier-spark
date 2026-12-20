extends "res://menus.gd"

var music=AudioStreamPlayer.new()
var sounds=[]
var sounds_at=0
var wait=1.5

var last_trial={}
var previous_trial={}
var from_forge=false
var options_from=""
var demo=false
var demo_time=0.0
var demo_step=0


func _ready():
	demo="preview" in OS.get_cmdline_user_args() and OS.has_feature("editor")
	if db==null:db=preload("res://studio.gd").new("" if demo else "user://spark-v1.")
	if db.error:say(db.error)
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
	if demo:db.rng.seed=1712

func change_music():
	if demo or DisplayServer.get_name()=="headless":return
	var track=load("res://audio/bgm_"+("dungeon" if page=="fight" else "shop")+".wav")
	if track!=music.stream:
		music.stream=track
		music.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		music.stream.loop_end=roundi(music.stream.get_length()*music.stream.mix_rate)
		music.play()
	music.volume_db=-19 if db.s.get("bgm",2)==2 else -29
	music.stream_paused=db.s.muted or demo or db.s.get("bgm",2)==0
	for player in sounds:
		if db.s.muted or db.s.get("sfx",2)==0:player.stop()

func sound(id):
	if DisplayServer.get_name()=="headless" or db.s.muted or demo or id=="" or db.s.get("sfx",2)==0:return
	var player=sounds[sounds_at]
	sounds_at=(sounds_at+1)%sounds.size()
	player.stream=load("res://audio/"+id+".wav")
	player.volume_db=-20 if id in ["attack_shoot","ui_click"] else -12
	if db.s.get("sfx",2)==1:player.volume_db-=10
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
	hot.clear()
	map_open=false
	loot_timer=0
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
	rebuild_scene()

func through(k):
	var delta=trail.atlas.DIR[k]*trail.atlas.PITCH
	var old_camera=trail.camera-delta
	var point=trail.pos-delta
	if not trail.travel(k):
		if trail.error!="":say(trail.error)
		return
	trail=preload("res://trail.gd").new()
	trail.boot(db)
	trail.pos=point if trail.atlas.accessible(trail.room,point,7,false) else trail.pos
	trail.camera=old_camera
	hot.clear()
	loot_timer=0
	rebuild_scene()
	sound("ui_open")

func room():
	trail=preload("res://trail.gd").new()
	trail.boot(db)
	screen("fight")
	position_camera()

func settle(result):
	if practice or panel=="end":return
	var consumed=db.get_card(trail.run.uid)
	if not consumed or consumed.state!="away":return
	var cardname=consumed.title
	var gold=db.s.gold
	var dust=db.s.dust
	var progress=trail.documented()
	if result=="撤退" and progress!=trail.run:progress.battles.back().stats.retired=true
	if transact("settle",progress,result):
		has_report=not progress.get("battles",[]).is_empty()
		summary=[{"胜利":"三幕通关，满载而归" if trail.chapter==2 else trail.act.boss+"已败，凯旋回店","撤退":"提前返航","失败":"冒险受挫"}[result],db.s.gold-gold,db.s.dust-dust,cardname,trail.run.get("visited",0)+trail.run.seen.size(),trail.run.get("kills",0),consumed.cost if not consumed.replica else 0,consumed.replica]
		panel="end"
		ttl=0
		sound("victory" if result=="胜利" else "defeat")
	elif trail.dead:
		# Don't try writing on every frame or permit a different payout.
		panel="retry"
		drag=-1
		stick=Vector2.ZERO
		hot.clear()

func choose_report(index):
	var reports=db.s.get("reports",[])
	if index<0 or index>=reports.size():return
	report_index=index
	battle_index=reports[index].battles.size()-1
	panel="history"

func rehearse():
	if not (panel=="history" or (panel=="report" and trail.rehearsing)):return
	var reports=db.s.get("reports",[])
	if db.s.run or report_index<0 or report_index>=reports.size():return
	var report=reports[report_index]
	if battle_index<0 or battle_index>=report.battles.size():return
	var row=report.battles[battle_index]
	var sim=preload("res://studio.gd").new()
	sim.s.guild=row.guild
	sim.s.cards=[report.card.duplicate(true)]
	sim.s.run=row.run.duplicate(true)
	var room_copy=preload("res://trail.gd").new()
	room_copy.boot(sim)
	if not room_copy.mobs or not room_copy.atlas.accessible(room_copy.room,row.pos,7,false):
		say("这一战暂时无法重练")
		return
	# Use normal drop rolls in this isolated room to keep gameplay RNG in sync.
	room_copy.pos=row.pos
	room_copy.camera=room_copy.focus_point()
	room_copy.rehearsing=true
	trail=room_copy
	practice=true
	screen("fight")
	position_camera()

func try_card():
	if not db.s.draft:return
	# Separate in-memory economy and RNG. The real draft never enters the dungeon.
	var sim=preload("res://studio.gd").new()
	sim.s.draft=db.s.draft.duplicate(true)
	sim.s.bad=db.s.bad
	sim.s.guild=db.s.get("guild",0)
	sim.rng.seed=1701
	if not sim.tx("finish") or not sim.tx("equip",sim.s.cards[0].uid) or not sim.tx("start"):return
	sim.s.run.step=1
	sim.s.run.entrance="S"
	sim.s.run.seed=1701
	sim.s.run.seen=[0,1]
	trail=preload("res://trail.gd").new()
	trail.boot(sim)
	trail.trial=true
	practice=true
	screen("fight")
	position_camera()

func return_card():
	if not practice:return
	practice=false
	screen("shop")
	panel="history" if trail.rehearsing else "forge"
	sync_scene()
	hot.clear()

func back():
	if panel=="retry":return
	if practice:
		return_card()
		return
	if map_open:map_open=false
	elif confirm!="":confirm=""
	elif panel in ["marks","guide"]:panel="forge"
	elif panel=="lantern":panel=letter_from
	elif panel in ["journal","history"]:panel="log"
	elif panel=="help" and page=="shop" and from_forge:panel="forge"
	elif panel=="options":panel=options_from
	elif panel=="end":screen("shop")
	elif panel=="forge" and db.s.draft:confirm="draft"
	elif panel!="":panel=""
	elif page=="fight":
		if not (trail.mode=="boss" and trail.cleared):panel="pause"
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
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:command("close")
	if what==NOTIFICATION_APPLICATION_RESUMED:rebuild_scene()
	# Scripted replays disable live input. Window focus changes must not pause
	# a replay or inject keyboard events into the recorded stick.
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_processing_input():
		if page=="fight" and trail:trail.clear_inputs()
		drag=-1
		stick=Vector2.ZERO
		if practice:
			return_card()
		elif page=="fight" and panel=="" and not demo and not (trail.mode=="boss" and trail.cleared):
			map_open=false
			panel="pause"

func command(cmd,a:Variant=0):
	if cmd not in ["dash","burst"]:sound("ui_click")
	match cmd:
		"retry_settle":
			if panel=="retry" and trail.dead:settle("失败")
		"history":
			if panel=="end":screen("shop")
			if page=="shop" and db.s.get("reports",[]):choose_report(0)
		"choose_report":
			if panel=="history":choose_report(a)
		"choose_room":
			if panel=="history" and a>=0 and a<db.s.reports[report_index].battles.size():battle_index=a
		"rehearse":rehearse()
		"journal":
			first_letter=false
			letter_index=0
			panel="journal"
		"read_letter":
			first_letter=false
			letter_index=a
		"turn_letter":first_letter=not first_letter
		"vow":
			if trail.mode=="shrine" and trail.cleared and trail.run.step not in trail.run.claimed and trail.pos.distance_to(trail.atlas.CENTER)<=62:
				panel="vow"
		"take_vow":
			if panel=="vow" and trail.reward("vow"):
				panel=""
				loot_timer=2.6
				loot_text="已立约  ·  在本幕首领倒下前依次点亮灯火"
				sound("chime")
			elif trail.error!="":say(trail.error)
		"adjust":
			var card=db.get_card(selected)
			if panel=="bag" or panel=="gate":
				if card and card.state=="bag":
					var level=db.reachable_price(card,price)
					if level>=0:price=level
		"lantern":
			if panel!="lantern":letter_from=panel
			receipt=false
			panel="lantern"
			sound("ui_open")
		"accept","decline":
			if panel=="lantern" and transact(cmd,a):
				sound("ui_open")
				if cmd=="decline":back()
		"follow":
			if panel=="lantern" and a==db.lantern_goal():
				if not db.s.draft or transact("track",a):command("forge")
		"delivery_card":
			var cards=db.s.cards.filter(db.can_deliver)
			if cards:
				var ix=maxi(0,cards.find(db.get_card(selected)))
				selected=cards[posmod(ix+a,cards.size())].uid
		"offer":
			if panel=="lantern" and db.can_deliver(db.get_card(a)):
				selected=a
				confirm="offer"
		"practice":try_card()
		"return_card":return_card()
		"close":back()
		"title":screen("cover")
		"home":screen("shop")
		"enter":
			if db.s.run:room()
			else:screen("shop")
		"setting":
			if transact("setting",a[0],a[1]):change_music()
		"mentor":
			if panel=="forge" and db.s.draft:
				var lesson=mentor.lesson(db,focus)
				if lesson[2]=="slot":command("slot",lesson[3])
				elif lesson[2]=="marks":command("marks")
				elif lesson[2]=="practice":command("practice")
				else:command("help")
		"mute":
			if transact("mute"):change_music()
		"options":
			options_from=panel
			panel="options"
		"guild","help","log","book","pause","forge","gate","bag":
			from_forge=cmd=="help" and panel=="forge"
			layer=0
			if not from_forge:focus=0
			price=1
			panel=cmd
			night=false
			if cmd=="forge" and db.s.draft:focus=clampi(db.s.draft.get("last",0),0,db.s.draft.ids.size()-1)
			if cmd=="gate" and db.group("worn"):selected=db.group("worn")[0].uid
			if cmd=="bag" and db.group("listed"):selected=db.group("listed")[0].uid
		"aid":transact("aid")
		"buy":
			if transact("buy",a):
				focus=0
				flash=0.5
				sound("forge_jackpot")
		"slot":focus=a
		"marks","guide":
			if not db.s.draft:return
			panel=cmd
			target_type=db.request_type()
			var goal=db.s.draft.get("goal","")
			if not goal:goal=db.imprint(db.s.draft)
			if goal:
				var pending_parts=db.ingredients(db.s.draft,goal,focus)
				for k in pending_parts.size():
					var tag=db.rules.inscriptions[goal].need[k]
					if pending_parts[k]==-1 and tag in db.rules.orders:
						target_type=tag
						break
			ttl=0
		"track":
			if panel=="marks" and transact("track",a):panel="forge"
		"target":target_type=a
		"inscribe":
			if panel=="marks" and transact("inscribe",a):
				panel="forge"
				sound("forge_jackpot")
		"temper":
			if panel=="guide" and transact("temper",focus,target_type):
				panel="forge"
				focus=db.s.draft.last
				sound("forge_roll")
				flash=0.55
		"roll","first":
			if not db.s.draft:return
			if transact(cmd,focus,int(a is String and a=="danger")):
				if db.s.draft:
					focus=clampi(focus,0,db.s.draft.ids.size()-1)
					ttl=0
				flash=0.55
				sound("forge_roll" if db.s.draft else "forge_break")
		"ask":confirm=a
		"review":
			if confirm=="unmarked":
				confirm=""
				command("marks")
		"cancel":confirm=""
		"agree":
			var action=confirm
			confirm=""
			match action:
				"offer":
					if panel=="lantern" and transact("deliver",selected,db.lantern_goal()):
						receipt=true
						letter_from=""
						sound("coin_sell")
				"night":
					if transact("start",1):room()
				"upgrade":transact("upgrade",db.s.get("guild",0))
				"risk":command("roll","danger")
				"unmarked":command("finish","skip")
				"empty":command("finish","empty")
				"plate":transact("plate",selected)
				"retreat":settle("撤退")
				"draft":panel=""
		"finish":
			if not db.s.draft:return
			var order=db.lantern_goal()
			if order and order!=db.imprint(db.s.draft) and not db.ingredients(db.s.draft,order).has(-1) and a not in ["skip","empty"]:
				confirm="unmarked"
			elif db.s.draft.ids.has("") and not (a is String and a=="empty"):
				confirm="empty"
			elif transact("finish"):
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
		"difficulty":
			if db.s.wins:night=not night
		"start":
			if night:confirm="night"
			elif transact("start"):room()
		"map":
			map_open=not map_open
			stick=Vector2.ZERO
			drag=-1
		"burst":trail.request_fan()
		"altar":
			if trail.mode=="cache" and trail.cleared and trail.run.step not in trail.run.claimed and trail.pos.distance_to(trail.atlas.CENTER)<=62:
				panel="altar"
		"seal":
			if panel=="altar" and trail.reward(a):
				panel=""
				loot_timer=2.4
				loot_text="%s  ·  金币 +%d    星砂 +%d"%[trail.cfg.seals[a].name,db.rules.drops.cache,db.rules.drops.cache_dust]
				sound("chest_open")
			elif trail.error!="":say(trail.error)
		"reward":
			if trail.reward(a):
				loot_timer=1.85
				loot_text="金币 +%d    星砂 +%d"%[db.rules.drops.cache,db.rules.drops.cache_dust] if a=="cache" else ("已恢复生命" if a=="heal" else "本次出征攻击加成已生效")
				sound("chest_open")
			elif trail.error!="":say(trail.error)
		"dash":trail.request_dash(axis())
		"descend":
			if not practice and trail.cleared and trail.mode=="boss" and transact("descend",trail.run):
				room()
				sound("ui_open")
		"settle":
			if trail.mode=="boss" and not trail.mobs:settle(a)
	if page=="fight" and (map_open or panel!=""):trail.clear_inputs()
	if panel!="":
		drag=-1
		stick=Vector2.ZERO
		lane.clear()
	hot.clear()
	sync_scene()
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
	if panel!="" or confirm!="" or map_open:return
	if page=="fight" and p.x<1130 and drag<0:
		drag=id
		pad=p
		stick=Vector2.ZERO
	if page=="shop":lane=nav.path(hero,(p/3).clamp(Vector2(22,55),Vector2(580,243)))

func _input(e):
	if demo:return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:command("close")
		elif e.keycode==KEY_T and panel=="forge" and not confirm:command("practice")
		elif not practice and e.keycode==KEY_M and not panel and page=="fight":command("map")
		elif map_open:return
		elif panel=="altar" and e.keycode in [KEY_1,KEY_2,KEY_3]:command("seal",e.keycode-KEY_1)
		elif not panel and page=="fight" and e.keycode==KEY_3:command("vow")
		elif not panel and page=="fight" and e.keycode==KEY_Q:command("burst")
		elif not panel and page=="fight" and not e.echo and e.keycode in [KEY_E,KEY_1,KEY_2]:
			if trail.mode=="cache":command("altar")
			elif trail.mode=="shrine":
				command("reward","power" if e.keycode==KEY_2 else "heal")
			elif trail.mode=="boss" and trail.cleared:
				if trail.chapter+1<trail.cfg.chapters.size() and e.keycode!=KEY_1:command("descend")
				else:command("settle","胜利")
		elif not panel and e.keycode==KEY_SPACE and page=="fight":command("dash")
		elif not panel and e.keycode==KEY_ENTER and page=="cover":command("enter")
		elif not panel and page=="shop" and e.keycode==KEY_L:command("lantern")
		elif not panel and page=="shop" and e.keycode in [KEY_F,KEY_B,KEY_E]:command({KEY_F:"forge",KEY_B:"bag",KEY_E:"gate"}[e.keycode])
	if e is InputEventScreenTouch:pointer(e.position,e.pressed,e.index)
	if e is InputEventScreenDrag and e.index==drag:stick=((e.position-pad)/60).limit_length()
	if e is InputEventMouse and e.device!=-1:
		mouse=e.position
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:pointer(mouse,e.pressed,100)
		if e is InputEventMouseMotion and drag==100:stick=((mouse-pad)/60).limit_length()

func axis():
	if not is_processing_input():return stick.limit_length()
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
		back_view=delta.y<-absf(delta.x)*0.7
		shop_side=absf(delta.x)>absf(delta.y)
		shop_phase=fposmod(shop_phase+delta.length()*TAU/36.0,TAU)
	shop_pace=move_toward(shop_pace,1.0 if walk else 0.0,dt*12)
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
			if absf(step.x)>0.01:a.face=step.x<0
			a.side=absf(step.x)>absf(step.y)
			a.cycle=fposmod(a.get("cycle",0.0)+minf(step.length(),79*dt)*TAU/31.0,TAU)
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
				for option in candidates:
					if db.interest(option,option.level,a.id)>db.interest(c,c.level,a.id):c=option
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
						say(db.PEOPLE[a.id]+" 买下了"+c.title+"    +%d 金币"%(db.s.gold-previous)+("  ·  账簿有新信" if db.s.patrons[a.id].count<3 else ""))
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
	if not panel and not map_open:
		if page=="shop":business(dt)
		if page=="fight":
			loot_timer-=dt
			if not trail.dead:trail.advance(dt,axis())
			if practice and trail.error!="":
				return_card()
				say(trail.error)
				return
			if trail.error!="":
				say(trail.error)
				panel="pause"
			elif trail.pending!="":through(trail.pending)
			if practice and (trail.dead or trail.cleared):
				if trail.rehearsing:
					rehearsal=trail.trial_result()
					rehearsal.loss=trail.last_loss
					rehearsal.lit=trail.lit
				else:
					previous_trial=last_trial if last_trial.get("uid",-1)==trail.run.uid else {}
					last_trial=trail.trial_result()
				panel="report"
				hot.clear()
				drag=-1
				stick=Vector2.ZERO
			elif trail.dead:settle("失败")
			sound(trail.sound)
			trail.sound=""
			shake=trail.consume_shake(dt,db.s.get("motion",1))
			position_camera()
	if demo:preview(dt)
	queue_redraw()

func _draw():
	hot.clear()
	scope(0)
	if panel in ["forge","marks","guide"]:
		forge_view()
		if panel!="forge":
			scope(0)
			rect(0,0,1800,810,Color("100a10b0"))
			scope(180)
			overlay()
	else:
		if page=="cover":cover()
		elif page=="shop":store_view()
		else:fight_view()
		if panel=="report":
			hot.clear()
			if trail.rehearsing:
				var original=db.s.reports[report_index].battles[battle_index]
				trial_report(rehearsal,original.stats,original)
			else:trial_report(last_trial,previous_trial)
		elif panel=="altar":
			hot.clear()
			scope(0)
			altar_art.draw(self,trail.cfg.seals,t)
			btn(1634,50,108,69,"返回","close")
		elif panel:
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
		if panel=="forge":
			frame(654,9,392,61,INK,GOLD)
			label(664,39,372,toast,20,BONE,1)
		else:
			frame(574,10,652,64,INK,GOLD)
			label(594,42,612,toast,24,BONE,1)


func preview(dt):
	demo_time+=dt
	if demo_time<(4.1 if page=="fight" and trail.mode=="boss" and trail.mobs else (1.63 if page=="fight" and not map_open and trail.mobs else 0.43)):return
	demo_time=0
	var names=["cover","shop","guild","forge","draft","marks","tracked","guide","rolled","practice","bag","start","forest","map","mine","cache","altar","boss","clear","crucible","clear2","oracle","finale","receipt"]
	var key=names[demo_step]
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../../work/v14/"+key+".png"))
	print(key)
	demo_step+=1
	match key:
		"cover":
			command("enter")
			wait=0
		"shop":command("guild")
		"guild":command("forge")
		"forge":
			command("buy",8)
			focus=2
		"draft":command("marks")
		"marks":
			for recipe in db.rules.inscriptions:
				if not db.ingredients(db.s.draft,recipe).has(-1):
					command("inscribe",recipe)
					break
			command("marks")
			command("track","fan")
		"tracked":command("guide")
		"guide":command("temper")
		"rolled":command("practice")
		"practice":
			command("return_card")
			command("finish")
		"bag":
			command("equip")
			command("start")
		"start":preview_room(1)
		"forest":command("map")
		"map":
			command("map")
			preview_room(5)
		"mine":preview_room(6)
		"cache":
			trail.pos=trail.atlas.CENTER
			command("altar")
		"altar":
			command("seal",0)
			preview_room(4)
		"boss":
			for m in trail.mobs:m.hp=0
		"clear":
			command("descend")
			preview_room(4)
		"crucible":
			for m in trail.mobs:m.hp=0
		"clear2":
			command("descend")
			preview_room(4)
		"oracle":
			for m in trail.mobs:m.hp=0
		"finale":command("settle","胜利")
		"receipt":get_tree().quit()

func preview_room(i):
	db.s.run.step=i
	db.s.run.entrance="S"
	db.s.run.seen=[0,1] if i==1 else [0,1,5,6] if i in [5,6] else [0,1,2,3,4]
	room()
