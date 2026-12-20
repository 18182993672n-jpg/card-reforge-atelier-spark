extends RefCounted

var db
var run
var ids
var stats
var rng=RandomNumberGenerator.new()
var pos=Vector2(224,182)
var atlas
var room
var cfg
var pending=""
var error=""
var grace=0.65
var flash_clear=0.0
var cleared=false
var camera=Vector2.ZERO
var sparks=[]
var left=false
var footfalls=[]
var echoes=[]
var walking=false
var stride_distance=0.0
var gait=0.0
var pace=0.0
var facing=Vector2.DOWN
var cast_dir=Vector2.DOWN
var heavy=false
var ready_cast=0.0
var aim_hold=0.0
var moving=false
var mobs=[]
var shots=[]
var boxes=[]
var fx=[]
var trace=[]
var age=0.0
var delay=0.25
var inv=0.0
var dash_time=0.0
var charge=0.0
var direction=Vector2.UP
var slash=0.0
var rage=0.0
var wound=0.0
var suppress=0.0
var hits=0
var fan_hits=0
var echo_hits=0
var dashes=0
var absorbed_total=0
var ward_flash=0.0
var mark=""
var extra_fan=0
var mode=""
var blooms=[]
var enraged=false
var blossom_timer=0.0
var chapter=0
var act
var trap={}
var boss_tail=1.0
var cast_count=0
var summoned=false

func trial_result():
	return {
		"uid":run.uid, "mark":mark, "won":not dead, "time":age,
		"normal":hits-fan_hits, "fan":fan_hits, "echo":echo_hits,
		"perfect":perfects, "parries":parries, "absorbed":absorbed_total, "dashes":dashes, "hp":maxi(0,ceili(run.hp)),
		"kills":run.get("kills",0), "enemies":run.get("kills",0)+mobs.size()
	}

func call_guards():
	summoned=true
	var places=[Vector2(65,80),Vector2(380,80),Vector2(65,207),Vector2(380,207)]
	places.sort_custom(func(x,y):return x.distance_squared_to(pos)>y.distance_squared_to(pos))
	for i in act.guards.size():
		var kind=act.guards[i]
		var spec=db.rules.monster[kind]
		var hp=spec[0]*act.hp*(cfg.hard.hp if run.get("night",false) else 1.0)
		var damage=spec[2]*act.damage*(cfg.hard.damage if run.get("night",false) else 1.0)
		var v=mobs[0].duplicate(true)
		for key in ["burn","stack","poison","ice","slow","shock","lock","tick","warn","flash","release","pace","gait"]:v[key]=0.0
		v.merge({"p":places[i],"kind":kind,"guard":true,"skin":kind,"hp":hp,"total":hp,"dmg":damage,"speed":spec[1],"cd":1.1,"marked":false,"moving":false,"repath":0.0},true)
		mobs.append(v)
		pop(v.p,"援军","ffd882")

var pulse=null
var pulse_next=0.0
var sound=""
var trial=false
var dead=false
var base_slots=3
var style
var fan_time
var chain=0
var last_target=null
var ward=0.0
var ward_max=0
var recharge=0.0
var cooldown=0.0
var volley=0
var between=0.0
var dash_cd=0.0
var wind=false
var fan_size=0
var queued_dash=false
var queued_fan=false
var queued_direction=Vector2.ZERO
var lamps=[]
var lit=0
var entry={}
var last_loss=""
var rehearsing=false

# Capture the live doorway position after through() has carried the player
# into this room. Never copy older journal entries into a new snapshot.
func begin_room():
	var q=run.duplicate(true)
	q.erase("battles")
	q.chapter=chapter
	entry={"run":q,"pos":pos,"title":room.title,"guild":db.s.get("guild",0)}

func documented():
	if not entry or cleared or trial or rehearsing:return run
	var q=run.duplicate(true)
	if not q.has("battles"):q.battles=[]
	var row=entry.duplicate(true)
	row.stats=trial_result()
	row.stats.won=not dead and mobs.is_empty()
	row.stats.kills=run.get("kills",0)-row.run.get("kills",0)
	row.stats.enemies=row.stats.kills+mobs.size()
	row.stats.loss=last_loss
	row.stats.lit=lit
	row.stats.lamps=lamps.size()
	q.battles.append(row)
	return q

func lose_health(amount,reason):
	if run.hp>0 and amount>0:last_loss=reason
	run.hp-=amount

func drain(reason):
	var amount=stats.max_hp*cfg.costs[reason].ratio
	lose_health(amount,reason)
	var loss=("%.2f"%amount).trim_suffix("0").trim_suffix("0").trim_suffix(".")
	pop(pos,db.index[reason].name+" −"+loss,"ff9688")
	damage_flash=0.21

func risk_note():
	var cost=cfg.costs.boiling_frog
	if cleared and mode!="boss" and "boiling_frog" in ids and run.hp<=stats.max_hp*cost.ratio*cost.seconds:
		return "温水煮青蛙  ·  下场可能失血倒下，先找泉水或撤退"
	if mobs and "perpetual_motion" in ids and not walking and age>0.35:
		return "永动机  ·  站立不动会失血"
	if mobs and "boiling_frog" in ids and age<cost.seconds:
		return "温水煮青蛙  ·  每秒失血 %d%%   还剩 %d 次"%[roundi(cost.ratio*100),int(cost.seconds)-floori(age)]
	return ""

func follow_lights(before):
	if lit>=lamps.size():return
	var target=lamps[lit]
	var nearest=Geometry2D.get_closest_point_to_segment(target,before,pos) if before!=pos else pos
	if nearest.distance_to(target)>cfg.pilgrimage.radius:return
	lit+=1
	sound="chime"
	cue("perfect",target)
	pop(target,"点亮 %d / %d"%[lit,lamps.size()],"ffe596")

var perfects=0
var last_perfect=-1
var cues=[]
var impulse=Vector2.ZERO
var damage_flash=0.0
var parries=0
var seen_attacks=0

func clear_inputs():
	queued_dash=false
	queued_fan=false
	queued_direction=Vector2.ZERO

func request_dash(axis):
	if dead or charge>cfg.handling.queue:return false
	queued_direction=axis.normalized() if axis.length()>0.12 else direction
	if charge<=0:
		dash(queued_direction)
	else:queued_dash=true
	return true

func request_fan():
	if dead or not mobs or cooldown>cfg.handling.queue or volley>0:return false
	if cooldown<=0:return burst()
	queued_fan=true
	return true

func cue(kind,point,ray=Vector2.UP):
	cues.append({"kind":kind,"p":point,"dir":ray if ray.length_squared()>0.01 else Vector2.UP,"age":0.0})
	if cues.size()>cfg.handling.history:cues.pop_front()

func perfect(in_sprint=false):
	# A dodge only counts once and only if a real hit intersected during travel.
	if last_perfect==dashes or (dash_time<=0 and not in_sprint) or dashes==0:return
	last_perfect=dashes
	perfects+=1
	cooldown=maxf(0.0,cooldown-cfg.handling.perfect_refund)
	cue("perfect",pos,direction)
	pop(pos+Vector2(0,-12),"精准闪避","87fce3")
	sound="chime"

func in_trap():
	if not trap:return false
	if chapter==2:return pos.distance_to(trap.safe)>trap.radius
	return trap.zones.any(func(area):return area.has_point(pos))

# Feet, clock and hint must describe the same hazard. Prioritise zones
# containing the player, then the earliest one that will actually resolve.
func warning():
	var event={}
	if trap:
		event={"kind":"crush" if chapter==1 else "eclipse","time":trap.time,"full":trap.full,"danger":in_trap()}
	elif pulse!=null:
		event={"kind":"thorn","time":pulse.left,"full":cfg.pulse_delay,"danger":pos.distance_to(pulse.center)<cfg.pulse_radius}
	for zone in blooms:
		var hit=pos.distance_to(zone.p)<=cfg.blossom.radius
		if event and (event.danger and not hit or event.danger==hit and event.time<=zone.time):continue
		event={"kind":"rose","time":zone.time,"full":zone.full,"danger":hit}
	return event

func threatened():
	return warning().get("danger",false)

func consume_shake(dt,intensity):
	impulse*=exp(-dt*23.0)
	if intensity==0:return Vector2.ZERO
	return impulse*(0.44 if intensity==1 else 1.0)*cos(age*94.0)

func attune():
	var seals=run.get("seals",[])
	var card=db.get_card(run.uid)
	mark=db.imprint(card)
	extra_fan=int(db.bonus(card,"fan"))
	ward_max=int(cfg.ward+db.bonus(card,"ward")+db.perk(1)+cfg.seals[1].value*seals.count(1))
	ward=ward_max
	fan_size=db.fan_count(card)+int(cfg.seals[0].value)*seals.count(0)
	dash_cd=cfg.dash*db.bonus(card,"dash",1.0)*pow(cfg.seals[2].value,seals.count(2))
	wind=2 in seals

func aim():
	var best=null
	for m in mobs:
		if m.hp>0 and (best==null or pos.distance_squared_to(m.p)<pos.distance_squared_to(best.p)) and atlas.clear_line(room,pos,m.p,2):best=m
	return best

func burst():
	if dead or not mobs or cooldown>0 or volley>0:return false
	if aim()==null or shots.size()>=cfg.max_shots:
		pop(pos,"移出掩体","ffda72")
		return false
	cooldown=fan_time
	volley=fan_size
	between=0
	return true

func arcs(m):
	var arc=[0.0]
	if m.kind=="crucible":
		arc=[-0.4,0.0,0.4] if not enraged else [-0.8,-0.4,0.0,0.4,0.8]
	elif m.kind=="oracle":
		arc=[]
		var count=16 if enraged else 10
		for j in count:arc.append(j*TAU/count+(0.18 if cast_count%2 else 0))
	elif m.kind=="stag":
		arc=[-0.64,-0.32,0.0,0.32,0.64]
		if enraged:
			for j in 12:arc.append(0.4+j*TAU/12)
	elif m.kind=="snake":arc=[-0.20,0.0,0.20]
	elif m.kind=="shroom":arc=[-0.11,0.11]
	if m.get("elite",false):arc.append_array([-0.45,0.45])
	return arc

func boot(game):
	db=game
	run=db.s.run.duplicate(true)
	ids=db.get_card(run.uid).ids
	cfg=db.rules.dungeon
	chapter=run.get("chapter",0)
	act=cfg.chapters[chapter]
	pulse_next=[cfg.pulse_first,cfg.crush.first,cfg.eclipse.first][chapter]
	var night=run.get("night",false)
	base_slots=db.get_card(run.uid).base
	style=cfg.styles[str(base_slots)]
	fan_time=cfg.fan_time-db.perk(2)
	attune()
	atlas=preload("res://atlas.gd").new(run.seed,cfg,chapter)
	atlas.attach(run)
	room=atlas.rooms[run.step]
	mode=room.mode
	boxes=room.boxes
	pos=atlas.ENTRY.get(run.entrance,Vector2(224,180))
	camera=focus_point()
	cleared=run.step in run.cleared
	if mode=="boss" and run.get("oath",-1)==chapter and not cleared:
		for pt in cfg.pilgrimage.routes[chapter].path:lamps.append(Vector2(pt[0],pt[1]))
	stats=db.rules.hero.duplicate(true)
	var plus=0
	var minus=0
	for id in ids:
		if id=="":continue
		var a=db.index[id]
		if a.polarity=="positive":plus+=1
		if a.polarity=="negative":minus+=1
		if a.category=="stat":
			var field=a.params.stat
			stats[field]+=a.params.value*(db.rules.hero[field] if field in ["attack","max_hp","attack_speed","move_speed"] else 1.0)
	if "good_luck" in ids:stats.attack+=plus*0.05*db.rules.hero.attack
	if "bounce_back" in ids:stats.attack+=minus*0.5*db.rules.hero.attack
	if "adult_choice" in ids:stats.attack+=(ids.size()-ids.count(""))*0.05*db.rules.hero.attack
	if "capybara" in ids:
		stats.move_speed*=0.5
		stats.damage_reduction+=0.3
	if "weak_kidneys" in ids:
		stats.attack_speed*=2
		stats.attack*=0.5
	if "nicotine" in ids:
		stats.attack*=2
		stats.damage_taken*=1.5
	if "throw_the_fight" in ids:stats.damage_taken*=1.5
	if "hundred_days_to_exam" in ids:stats.attack*=0.8
	for k in ["attack","max_hp","attack_speed","move_speed","crit_damage"]:
		stats[k]=maxf(stats[k],db.rules.hero[k]*0.25)*(0.5 if run.bad else 1.0)*(2 if run.life else 1)
	stats.move_speed=minf(190,stats.move_speed)
	stats.damage_reduction=clampf(stats.damage_reduction,0,0.9)
	stats.evasion=clampf(stats.evasion,0,0.9)
	stats.max_hp=roundi(stats.max_hp)
	if "insult_the_designer" in ids:stats.max_hp=1
	if run.hp<0:run.hp=stats.max_hp
	rng.seed=run.seed+chapter*131071+run.step*721+(1133 if run.mine else 0)
	if cleared or mode not in ["fight","boss"]:return
	var roster=cfg.normal+cfg.mine if chapter==2 else (cfg.mine if run.mine else cfg.normal)
	var count=int(cfg.enemies[2 if run.mine else (0 if run.step==1 else 1)])
	if night:count+=int(cfg.hard.extra)
	if "come_here" in ids:count=ceili(count*1.5)
	var spawns=[]
	for coords in cfg.spawns:
		var loc=Vector2(coords[0],coords[1])
		if atlas.accessible(room,loc,8,false) and loc.distance_to(pos)>94:spawns.append(loc)
	for y in [62,106,156,202]:
		for x in range(50,420,47):
			var loc=Vector2(x,y)
			if loc.distance_to(pos)>100 and atlas.accessible(room,loc,8,false) and not spawns.any(func(v):return loc.distance_to(v)<40):spawns.append(loc)
	if mode=="boss":
		spawns=[Vector2(224,147)]
		count=1
	for i in mini(count,spawns.size()):
		var kind=roster[i] if i<roster.size() else roster[rng.randi_range(0,roster.size()-1)]
		if mode=="boss":kind=cfg.leaders[chapter]
		var spec=db.rules.monster[kind].duplicate()
		if mode!="boss":
			spec[0]*=act.hp
			spec[2]*=act.damage
		if night:
			spec[0]*=cfg.hard.hp
			spec[1]*=cfg.hard.speed
			spec[2]*=cfg.hard.damage
		var p=spawns[i]
		var elite=run.step in [5,7] and kind in cfg.ranged and not mobs.any(func(e):return e.elite)
		var hp=(cfg.elite_hp if elite else 1.0)*spec[0]*(cfg.mine_hp if run.mine else 1.0)
		var skin=kind
		if chapter==2 or run.step==7 or (run.step==5 and mobs.any(func(e):return e.kind==kind)) or (run.step==2 and i%2==0):
			skin=cfg.variants.get(kind,kind)
		mobs.append({"phase":i*0.37,"skin":skin,"elite":elite,"p":p,"kind":kind,"hp":hp,"total":hp,"speed":spec[1],"dmg":spec[2],"cd":1.0+i*0.22,"flash":0.0,"warn":0.0,"aim":pos,"burn":0.0,"stack":0,"poison":0.0,"ice":0.0,"slow":0.0,"shock":0.0,"lock":0.0,"tick":0.0,"marked":false,"moving":false})
	for id in ids:
		if id!="":record(id,"enter")

func record(id,trigger):
	trace.append([run.uid,id,run.step,age,trigger])
	if trace.size()>120:trace.pop_front()

func pop(p,label,color):
	fx.append({"p":p,"label":label,"color":Color(color),"ttl":0.58})

func damage_text(m,amount,crit):
	# Coalesce only rapid direct hits on the exact same mob. Keep burns/rewards separate.
	for i in range(fx.size()-1,-1,-1):
		var f=fx[i]
		if not f.has("victim") or not is_same(f.victim,m) or f.ttl<0.31:continue
		f.sum+=amount
		f.n+=1
		f.crit=f.crit or crit
		f.label=("%d!" if f.crit else "%d")%f.sum+" · "+str(f.n)+"击"
		f.color=Color("ffe264" if f.crit else "fff4d1")
		f.p=m.p
		f.ttl=0.58
		return
	pop(m.p,("%d!" if crit else "%d")%amount,"ffe264" if crit else "fff4d1")
	fx.back().merge({"victim":m,"sum":amount,"n":1,"crit":crit})

func focus_point():
	# Follow the explorer more closely in the passages, reveal space ahead in the arena.
	var anchor=Vector2(224,124)
	var relative=pos-anchor
	var target=anchor+relative*Vector2(0.16,0.11)
	if not cleared and mode in ["fight","boss"]:return target
	if absf(relative.x)>150:target.x+=signf(relative.x)*(absf(relative.x)-150)*0.89
	if absf(relative.y)>70:target.y+=signf(relative.y)*(absf(relative.y)-70)*0.85
	if pos.x<16 or pos.x>432:target.x=pos.x-clampf(relative.x,-123,123)
	if pos.y<32 or pos.y>240:target.y=pos.y-clampf(relative.y,-60,60)
	return target

func advance(dt,axis):
	error=""
	if mode=="boss" and cleared:return
	if not entry and mobs and not trial and not rehearsing:begin_room()
	tick(dt,axis)
	camera=camera.lerp(focus_point(),1.0-exp(-9*dt))
	flash_clear=maxf(0,flash_clear-dt)
	if dead or mobs:return
	if not cleared:
		var progress=documented()
		if lamps:
			progress=progress.duplicate(true)
			progress.flames=lit
		if not checkpoint("clear",progress):return
		cleared=true
		if mode=="fight":flash_clear=1.5
	if mode=="boss":return
	var k=atlas.crossing(room,pos)
	if k!="":pending=k

func checkpoint(event,q):
	var copy=q.duplicate(true)
	if not db.tx("checkpoint",copy,event):
		error=db.error
		return false
	run=db.s.run.duplicate(true)
	return true

func travel(k):
	if dead or mobs or not cleared or k not in room.doors or mode=="boss":return false
	if atlas.crossing(room,pos)!=k:return false
	var q=run.duplicate(true)
	q.step=room.doors[k]
	q.entrance=atlas.REVERSE[k]
	return checkpoint("travel",q)

func reward(choice):
	if dead or not cleared or mode not in ["cache","shrine"] or run.step in run.claimed:return false
	if pos.distance_to(atlas.CENTER)>62:return false
	var q=run.duplicate(true)
	var loot=db.rules.drops
	if mode=="cache":
		if choice not in [0,1,2]:return false
		q.choice=choice
		q.gold+=int(loot.cache)
		q.dust+=int(loot.cache_dust)
	elif choice=="vow":q.vow=chapter
	elif choice=="heal":q.hp=minf(stats.max_hp,q.hp+stats.max_hp*loot.health)
	elif choice=="power":q.bonus+=loot.power
	else:return false
	if not checkpoint("claim",q):return false
	if mode=="cache":attune()
	return true

func move(p,step,r,player=false):
	var steps=maxi(1,ceili(step.length()/4))
	for j in steps:
		for axis in [Vector2(step.x,0),Vector2(0,step.y)]:
			var q=p+axis/steps
			if atlas.accessible(room,q,r,player and cleared and mode!="boss"):p=q
	return p

func dash(axis=Vector2.ZERO):
	if charge>0 or dead:return
	if axis.length_squared()>0.01:direction=axis.normalized()
	queued_dash=false
	dashes+=1
	cue("dash",pos,direction)
	charge=dash_cd
	if base_slots==3 and cooldown>0:
		cooldown=maxf(0,cooldown-style.value)
		pop(pos,"疾风","80eadb")
	inv=maxf(inv,cfg.handling.invincible)
	dash_time=cfg.handling.duration
	sound="dash"

func hurt(value,enemy=null,in_sprint=false,reason="shot"):
	if inv>0:
		perfect(in_sprint)
		return
	var dodge=stats.evasion+(0.75 if moving and "king_of_qin" in ids else 0)
	if rng.randf()<minf(dodge,0.9) or (enemy!=null and enemy.poison>0 and "breaking_bad" in ids and rng.randf()<0.5):
		pop(pos,"闪避","88fff1")
		inv=0.32
		return
	if enemy!=null and enemy.poison>0 and "breaking_bad" in ids:value*=0.8
	if "legendary_gaming" in ids:value*=1.5
	var dmg=maxi(1,roundi(value*stats.damage_taken*(1-stats.damage_reduction)*(1.25 if wound>0 else 1)))
	recharge=cfg.regen_delay
	var absorbed=mini(dmg,floori(ward))
	ward-=absorbed
	absorbed_total+=absorbed
	if absorbed>0:ward_flash=0.26
	dmg-=absorbed
	lose_health(dmg,reason)
	if absorbed>0:pop(pos+Vector2(24,-8),"盾 −%d"%absorbed,"71edff")
	if enemy!=null and "repay_evil_with_kindness" in ids:enemy.hp=minf(enemy.total,enemy.hp+dmg)
	if "revenge" in ids:rage=3
	if "salt_in_the_wound" in ids and (rng.randf()<0.01 or "all_in" in ids):wound=5
	if dmg:pop(pos,"−%d"%dmg,"ff9688")
	inv=0.58
	var incoming=enemy.p.direction_to(pos) if enemy!=null and enemy.has("p") else Vector2.DOWN
	damage_flash=0.21 if dmg else 0.0
	impulse=incoming*(9 if dmg else 3)
	cue("wound" if dmg else "ward",pos-Vector2(0,12),incoming)
	sound="hit_normal" if dmg else "ward"

func proc(m,kind):
	if m.lock>0 and kind in ["burn","shock"]:return
	if kind=="burn":
		m.stack=mini(5,m.stack+1) if "forest_arson" in ids else 1
	if kind=="ice":
		if m.kind in cfg.leaders and age<m.get("thaw",0):return
		m.hp-=m.total*minf(0.05,cfg.boss_cap) if m.kind in cfg.leaders else m.total*0.05
		m.slow=7
		if m.burn>0 and "steam" in ids:
			m.hp-=m.total*0.05
			m.marked=true
	m[kind]=2.0 if kind=="ice" else 5.0
	if kind=="ice" and m.kind in cfg.leaders:
		m.ice=cfg.boss_freeze
		m.thaw=age+cfg.boss_resist
	if m.burn>0 and m.shock>0 and "electric_spark" in ids:
		m.hp-=m.total*(0.05 if m.kind in cfg.leaders else 0.2)
		m.burn=0
		m.shock=0
		m.lock=5
		pop(m.p,"电火花","ffde77")
		record("electric_spark","combo")

func fire(target,strong=false):
	var base=db.rules.hero
	var atk=stats.attack+base.attack*(run.bonus+run.growth*0.05)
	var rate=stats.attack_speed+base.attack_speed*run.growth*0.01
	if "broaden_horizons" in ids:atk*=1+0.05*(run.get("visited",0)+run.seen.size())
	if "bull_market_quant" in ids:rate*=1+0.1*mobs.size()
	if rage>0:
		atk*=2
		rate*=2
	if suppress>0:
		atk-=maxf(0,atk-base.attack)/2
		rate-=maxf(0,rate-base.attack_speed)/2
	if not strong and "hundred_days_to_exam" in ids and rng.randf()<0.2:run.growth=mini(40,run.growth+1)
	if "market_correction" in ids:atk*=2 if rng.randf()<0.5 else 0
	if ("mentor" in ids and rng.randf()<0.25) or ("student_council_officer" in ids and rng.randf()<0.1) or ("all_in" in ids and ("mentor" in ids or "student_council_officer" in ids)):suppress=5
	if strong:atk*=cfg.fan_multiplier
	else:delay=1.0/maxf(0.3,rate)
	if absf(target.p.x-pos.x)>3:left=target.p.x<pos.x
	cast_dir=pos.direction_to(target.p)
	facing=cast_dir
	heavy=strong
	ready_cast=0.0
	aim_hold=0.42
	slash=0.18
	sound="attack_shoot"
	shots.append({"p":pos,"meteor":strong and volley<extra_fan,"strong":strong,"target":target,"dmg":atk,"ttl":2.0})

func impact(m,dmg,echo=false,kind="hit"):
	if "carve_the_boat" in ids and rng.randf()<0.2:
		pop(m.p,"落空","ccc3e0")
		return
	if echo:echo_hits+=1
	else:hits+=1
	if base_slots==8:
		chain=mini(int(style.cap),chain+1) if is_same(last_target,m) else 0
		last_target=m
		dmg*=1+chain*style.value
	if base_slots==5 and not echo and hits%int(style.every)==0 and shots.size()<cfg.max_shots:
		var other=null
		for v in mobs:
			if is_same(v,m) or v.hp<=0 or not atlas.clear_line(room,m.p,v.p,2):continue
			if other==null or v.p.distance_to(m.p)<other.p.distance_to(m.p):other=v
		if other!=null:
			shots.append({"strong":true,"echo":true,"origin":m.p,"p":m.p,"target":other,"ttl":2.0,"dmg":dmg*style.value})
			pop(m.p+Vector2(0,-17),"回响","ffc35c")
	if m.shock>0:dmg*=1.1
	if "demanding_client" in ids:
		var bonus=1.0
		for k in ["poison","shock","ice","burn"]:
			if m[k]>0:bonus+=0.5
		dmg*=bonus
	var crit=rng.randf()<stats.crit_rate
	if crit:dmg*=stats.crit_damage
	dmg=maxi(0,roundi(dmg))
	if stats.lifesteal>0:run.hp=minf(stats.max_hp,run.hp+minf(m.hp,dmg)*stats.lifesteal)
	m.hp-=dmg
	m.flash=0.13
	if dmg>0:
		var ray=pos.direction_to(m.p)
		cue("crit" if crit else kind,m.p-Vector2(0,14),ray)
		if crit:impulse=-ray*4.0
		if crit or kind in ["meteor","echo"]:m.hold=0.038
	damage_text(m,dmg,crit)
	if crit:sound="hit_crit"
	elif kind=="echo":sound="resonate"
	var initial=m.hp
	var map=cfg.status
	for id in ids:
		if map.has(id) and ("all_in" in ids or rng.randf()<0.5):
			proc(m,map[id])
			record(id,"hit")
		if id=="watermelon_ambush":
			for k in ["poison","shock","ice","burn","slow"]:m[k]=0
			proc(m,["burn","shock","ice","poison"][rng.randi_range(0,3)])
			record(id,"hit")
		if not echo and hits%10==0 and id in ["blizzard","rolling_thunder"]:
			for v in mobs:
				if rng.randf()<0.5 or "all_in" in ids:proc(v,"ice" if id=="blizzard" else "shock")
			record(id,"area")

	if m.kind in cfg.leaders:m.hp=maxf(m.hp,initial-m.total*cfg.boss_cap)

func monster(m,dt):
	var old=m.p
	m.hold=maxf(0,m.get("hold",0.0)-dt)
	_monster_step(m,dt)
	if m.ice>0:return
	var distance=old.distance_to(m.p)
	m.anim=m.get("anim",m.get("phase",0.0))+(0.0 if m.hold>0 else dt)
	m.pace=move_toward(m.get("pace",0.0),1.0 if distance>0.001 else 0.0,dt*10)
	m.gait=fposmod(m.get("gait",0.0)+TAU*distance/(50.0 if m.kind in cfg.leaders else 24.0),TAU)
	m.release=maxf(0.0,m.get("release",0.0)-dt)
	var aim=pos
	if m.warn>0 or m.release>0:aim=m.get("aim",pos)
	elif distance>0.001:aim=m.p+(m.p-old).normalized()*40
	var dir=m.p.direction_to(aim)
	if absf(dir.x)>0.16:m.look_left=dir.x<0
	if dir.y< -0.62:m.rear=true
	elif dir.y> -0.43:m.rear=false
	if absf(dir.x)>0.62:m.side=true
	elif absf(dir.x)<0.4:m.side=false

func _monster_step(m,dt):
	for k in ["burn","poison","ice","slow","shock","flash","lock"]:m[k]=maxf(0,m[k]-dt)
	if m.burn<=0:m.stack=0
	var dx=m.p.x-pos.x
	if absf(dx)>8 or not m.has("face_left"):m.face_left=dx>0
	if absf(dx)>55:m.profile=true
	elif absf(dx)<30:m.profile=false
	var dist=m.p.distance_to(pos)
	m.tick+=dt
	if m.tick>=1:
		m.tick-=1
		var dot=0.02*(m.stack+int(m.poison>0)+int(dist<85 and "heavenly_music" in ids))
		if dot>0:
			m.hp-=m.total*(minf(dot,cfg.boss_cap) if m.kind in cfg.leaders else dot)
			pop(m.p,"灼蚀" if m.stack else "侵蚀","b3ef8f")
	if m.hp<=0 or m.ice>0:return
	var boss=m.kind in cfg.leaders
	if boss and chapter>0:
		enraged=m.hp<=m.total*0.5
		if age>=pulse_next and not trap:
			cast_count+=1
			var ruleset=cfg.crush if chapter==1 else cfg.eclipse
			var delay=ruleset.delay*(0.85 if enraged else 1.0)
			trap={"time":delay,"full":delay,"zones":[],"damage":ruleset.damage*(cfg.hard.damage if run.get("night",false) else 1)}
			if chapter==1:
				var span=ruleset.width
				if enraged or cast_count%2==1:
					trap.zones.append(Rect2(pos.x-span,32,2*span,208))
				if enraged or cast_count%2==0:
					trap.zones.append(Rect2(16,pos.y-span,416,2*span))
			else:
				var shift=Vector2(74 if pos.x<224 else -74,34 if pos.y<136 else -34)
				trap.safe=(pos+shift).clamp(Vector2(76,83),Vector2(372,190))
				trap.radius=ruleset.radius*(0.8 if enraged else 1.0)
			pulse_next=age+ruleset.gap*(0.82 if enraged else 1.0)
	if m.kind=="stag" and age>=pulse_next and pulse==null:
		pulse={"center":pos,"left":cfg.pulse_delay}
		pulse_next=age+cfg.pulse_gap
	if m.kind=="stag" and m.hp<=m.total*0.5:
		if not enraged:
			enraged=true
			pop(m.p,"花雨","ffbfac")
		blossom_timer-=dt
		if blossom_timer<=0:
			blossom_timer=cfg.blossom.gap
			for j in int(cfg.blossom.count):
				var center=pos if j==0 else Vector2(rng.randi_range(85,395),rng.randi_range(92,211))
				var duration=cfg.blossom.delay+cfg.blossom.stagger*j
				blooms.append({"p":center,"time":duration,"full":duration})
	var ranged=m.kind in cfg.ranged
	var visible=atlas.clear_line(room,m.p,pos,2)
	var speed=m.speed*(0.8 if m.slow>0 or m.shock>0 else 1)
	m.moving=false
	if m.warn>0:
		m.warn-=dt
		if m.warn<=0:
			m.cd=(cfg.elite_rate if m.elite else 1.0)*(1.55 if ranged else 1.0)*(0.5 if "come_here" in ids else 1)
			if m.marked and rng.randf()<0.2:return
			m.release=0.21
			if not ranged:cue("claw",m.p,m.p.direction_to(m.aim))
			if ranged:
				var vec=m.p.direction_to(m.aim)
				for a in arcs(m):
					if shots.size()<cfg.max_shots:shots.append({"p":m.p,"v":vec.rotated(a)*110,"ttl":4.0,"dmg":m.dmg,"source":m})
			elif visible and dist<37:hurt(m.dmg,m,false,"claw")
		return
	m.cd-=(0.8 if m.shock>0 else 1)*dt
	if m.cd<=0 and visible and dist<(440 if ranged else 26):
		m.warn=0.65 if ranged else 0.36
		seen_attacks+=1
		m.aim=pos
		if m.aim.is_equal_approx(m.p):m.aim+=Vector2.DOWN
		m.wind_duration=m.warn
	elif dist>(132 if ranged else 17) or not visible:
		if age>=m.get("repath",0.0) or m.p.distance_to(m.get("go",m.p))<2:
			m.go=atlas.waypoint(room,m.p,pos)
			m.repath=age+0.22
		var vec=m.p.direction_to(m.go)
		for other in mobs:
			if other==m:continue
			var sep=m.p-other.p
			if sep.length()<22:vec+=sep.normalized()*(1-sep.length()/22.0)*0.85
		m.p=move(m.p,vec.limit_length()*speed*dt,6)
		if boss:m.p=m.p.clamp(Vector2(80,138),Vector2(368,199))
		m.moving=true

func tick(dt,axis):
	if dead:return
	var old_age=age
	age+=dt
	recharge-=dt
	if recharge<=0:ward=minf(ward_max,ward+cfg.regen*dt)
	cooldown=maxf(0,cooldown-dt)
	damage_flash=maxf(0,damage_flash-dt)
	for j in range(cues.size()-1,-1,-1):
		cues[j].age+=dt
		if cues[j].age>=0.38:cues.remove_at(j)
	if queued_fan and cooldown<=0:
		queued_fan=false
		burst()
	between-=dt
	for v in sparks.duplicate():
		v.life-=dt
		v.p+=v.vel*dt
		v.vel*=exp(-6*dt)
		if v.life<=0:sparks.erase(v)
	for f in fx.duplicate():
		f.ttl-=dt
		if f.ttl<0:fx.erase(f)
	inv-=dt
	charge=maxf(0,charge-dt)
	if queued_dash and charge<=0:dash(queued_direction)
	var sprint=minf(dt,dash_time)
	dash_time=maxf(0.0,dash_time-dt)
	delay-=dt
	rage-=dt
	wound-=dt
	suppress-=dt
	slash-=dt
	ward_flash=maxf(0,ward_flash-dt)
	moving=axis.length()>0
	if moving and sprint<=0:
		direction=axis.normalized()
		if axis.x!=0 and aim_hold<=0:left=axis.x<0
	var speed=stats.move_speed
	if cleared and moving:speed=maxf(145.0,speed)
	if not cleared and "nicotine" in ids and age>=12 and fmod(age,12)<2:speed*=0.5
	aim_hold-=dt
	var before=pos
	if sprint>0:pos=move(pos,direction*cfg.handling.speed*sprint,7,true)
	var sprint_end=pos
	if dt>sprint:pos=move(pos,axis*speed*(dt-sprint),7,true)
	if lamps and not cleared:follow_lights(before)
	var travelled=pos.distance_to(before)
	walking=travelled>0.01
	pace=move_toward(pace,1.0 if walking and dash_time<=0 else 0.0,dt*12)
	if walking:
		if aim_hold<=0:facing=before.direction_to(pos)
		if dash_time<=0:
			var sign_step=-1.0 if (pos-before).dot(facing)<0 else 1.0
			gait=fposmod(gait+sign_step*travelled*TAU/39.0,TAU)
	stride_distance+=travelled
	for echo in echoes.duplicate():
		echo.life-=dt
		if echo.life<=0:echoes.erase(echo)
	if sprint>0 and walking and (not echoes or pos.distance_to(echoes.back().p)>=8):
		echoes.append({"p":before,"life":0.135,"left":left,"facing":facing,"gait":gait,"age":age})
		if echoes.size()>4:echoes.pop_front()
	for step in footfalls.duplicate():
		step.life-=dt
		if step.life<=0:footfalls.erase(step)
	if walking and stride_distance>=(9 if dash_time>0 else 19.5):
		stride_distance=0
		footfalls.append({"p":before,"dir":before.direction_to(pos),"life":0.36,"dash":dash_time>0})
	if mobs.is_empty() or age<grace:
		ready_cast=0.0
		return
	if floori(age)>floori(old_age):
		if "boiling_frog" in ids and floori(age)<=cfg.costs.boiling_frog.seconds:drain("boiling_frog")
		if "perpetual_motion" in ids and not walking:drain("perpetual_motion")
	if trap:
		trap.time-=dt
		if trap.time<=0:
			var danger=in_trap()
			if danger:hurt(trap.damage,null,false,"crush" if chapter==1 else "eclipse")
			else:pop(pos,"避开","9bffce")
			for j in 20:
				var ray=Vector2.RIGHT.rotated(TAU*j/20)
				var at=trap.safe+ray*trap.radius if chapter==2 else trap.zones[0].get_center()+ray*cfg.crush.width
				sparks.append({"p":at,"vel":ray*110,"life":0.34})
			trap={}
	if pulse!=null:
		pulse.left-=dt
		if pulse.left<=0:
			cue("thorn",pulse.center)
			if pos.distance_to(pulse.center)<cfg.pulse_radius:hurt(cfg.pulse_damage,null,false,"thorn")
			pulse=null
	for zone in blooms.duplicate():
		zone.time-=dt
		if zone.time<=0:
			cue("rose",zone.p)
			if pos.distance_to(zone.p)<=cfg.blossom.radius:hurt(cfg.blossom.damage,null,false,"rose")
			blooms.erase(zone)
			pop(zone.p,"花雨","ffacac")
	var nearest=null
	for m in mobs:
		monster(m,dt)
		if m.hp>0 and atlas.clear_line(room,pos,m.p,2) and (nearest==null or pos.distance_to(m.p)<pos.distance_to(nearest.p)):nearest=m
	if mode=="boss" and chapter>0 and enraged and not summoned and mobs[0].hp>0:
		call_guards()
	ready_cast=0.0
	if nearest!=null and slash<=0 and dash_time<=0:
		facing=pos.direction_to(nearest.p)
		if absf(facing.x)>0.1:left=facing.x<0
		aim_hold=0.12
		ready_cast=1.0-smoothstep(0.0,0.14,delay)
	if nearest!=null and volley>0 and between<=0 and shots.size()<cfg.max_shots:
		volley-=1
		between=cfg.fan_interval
		fire(nearest,true)
	if nearest!=null and delay<=0 and shots.size()<cfg.max_shots:fire(nearest)
	for b in shots.duplicate():
		b.ttl-=dt
		var origin=b.p
		if b.has("target"):
			var m=b.target
			b.p=b.p.move_toward(m.p,340*dt)
			if m.hp<=0 or not atlas.clear_line(room,origin,b.p,1.5):b.ttl=0
			elif b.p.distance_to(m.p)<8:
				var before_hits=hits
				impact(m,b.dmg,b.get("echo",false),"echo" if b.get("echo",false) else ("meteor" if b.get("meteor",false) else ("fan" if b.strong else "hit")))
				if hits>before_hits:
					if b.strong:fan_hits+=1
					else:cooldown=maxf(0,cooldown-cfg.fan_hit)
				b.ttl=0
		else:
			b.p+=b.v*dt
			if not atlas.accessible(room,b.p,2,false) or not atlas.clear_line(room,origin,b.p,2):b.ttl=0
			else:
				# The last tick can contain both a dash and a walking segment.
				# Only crossings on the first segment can earn a parry or refund.
				var split=origin+b.v*sprint
				var closest=INF
				if sprint>0:
					closest=Geometry2D.get_closest_point_to_segment(Vector2.ZERO,origin-before,split-sprint_end).length()
				if wind and closest<cfg.parry:
					parries+=1
					cue("ward",split,-b.v.normalized())
					b.ttl=0
					sparks.append({"p":split,"vel":-b.v,"life":0.28})
				elif closest<cfg.handling.contact:
					hurt(b.dmg,b.source,true)
					b.ttl=0
				elif dt>sprint and Geometry2D.get_closest_point_to_segment(Vector2.ZERO,split-sprint_end,b.p-pos).length()<cfg.handling.contact:
					hurt(b.dmg,b.source)
					b.ttl=0

		if b.ttl<=0:shots.erase(b)
	if mode=="boss":
		var ratio=clampf(mobs[0].hp/mobs[0].total,0,1)
		boss_tail=ratio if db.s.get("motion",1)==0 else maxf(ratio,lerpf(boss_tail,ratio,1-exp(-dt*6.5)))
		if mobs[0].hp<=0:mobs.resize(1)
	for m in mobs.duplicate():
		if m.hp<=0:
			mobs.erase(m)
			var income=0 if trial or m.get("guard",false) else int(db.rules.drops.kill)*(int(db.rules.drops.mine) if run.mine else 1)
			run.gold+=income
			run.kills=run.get("kills",0)+1
			for j in 12:
				sparks.append({"p":m.p-Vector2(0,10),"vel":Vector2.RIGHT.rotated(TAU*j/12)*randf_range(64,153),"life":0.38})
			if not trial and not m.get("guard",false) and (rng.randf()<db.rules.drops.chance or ("legendary_gaming" in ids and rng.randf()<0.05)):run.dust+=1
			if m.kind in cfg.leaders:run.dust+=int(db.rules.drops.boss_dust)
			if income>0:pop(m.p,"+%d 金"%income,"ffda72")
			sound="explosion"
	if run.hp<=0:
		if "second_life" in ids and not run.life:
			run.life=true
			for k in ["attack","max_hp","move_speed","attack_speed","crit_damage"]:stats[k]*=2
			run.hp=stats.max_hp
			last_loss=""
			pop(pos,"重生","92fff2")
		else:dead=true
	if mobs.is_empty():
		queued_fan=false
		shots.clear()
		blooms.clear()
		trap={}
		pulse=null
