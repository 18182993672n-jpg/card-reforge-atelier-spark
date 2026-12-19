extends RefCounted

var db
var run
var ids
var stats
var rng=RandomNumberGenerator.new()
var pos=Vector2(240,205)
var left=false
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
var mode=""
var blooms=[]
var enraged=false
var blossom_timer=0.0
var sound=""
var shake=0.0
var dead=false

func boot(game):
	db=game
	run=db.s.run.duplicate(true)
	ids=db.get_card(run.uid).ids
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
	rng.seed=run.seed+run.step*721+(1133 if run.mine else 0)
	mode=["start","fight","fight","cache","boss"][run.step]
	if mode in ["start","cache"]:return
	# Paired obstacles stay out of the central lane and the spawn rows.
	if mode=="fight":
		var x=rng.randi_range(98,171)
		var y=rng.randi_range(124,151)
		var pattern=rng.randi_range(0,2)
		boxes=[Rect2(x-15,y-13,30,26),Rect2(465-x,266-y,30,26)]
		if pattern==1:
			boxes[1].position.y=y-13
			boxes.append(Rect2(225,164,30,26))
		elif pattern==2:
			boxes=[Rect2(122,154,30,26),Rect2(328,154,30,26),Rect2(225,108,30,26)]
	var roster=["mole","bat","snake","spider"] if run.mine else ["slime","shroom","wolf"]
	var count=3+run.step if mode=="fight" else 1
	if "come_here" in ids:count=ceili(count*1.5)
	for i in count:
		var kind=roster[rng.randi_range(0,roster.size()-1)]
		if i==0:kind="stag" if mode=="boss" else roster[0]
		elif i<roster.size():kind=roster[i]
		var spec=db.rules.monster[kind]
		var p=Vector2(240,137) if kind=="stag" else Vector2(55+370.0*(i+0.5)/count,rng.randi_range(71,89))
		var hp=spec[0]*(1.18 if run.mine else 1.0)
		mobs.append({"p":p,"kind":kind,"hp":hp,"total":hp,"speed":spec[1],"dmg":spec[2],"cd":1.0+i*0.22,"flash":0.0,"warn":0.0,"aim":pos,"burn":0.0,"stack":0,"poison":0.0,"ice":0.0,"slow":0.0,"shock":0.0,"lock":0.0,"tick":0.0,"marked":false,"moving":false})
	for id in ids:
		if id!="":record(id,"enter")

func record(id,trigger):
	trace.append([run.uid,id,run.step,age,trigger])
	if trace.size()>120:trace.pop_front()

func pop(p,label,color):
	fx.append({"p":p,"label":label,"color":Color(color),"ttl":0.58})

func move(p,step,r):
	for axis in [Vector2(step.x,0),Vector2(0,step.y)]:
		var q=(p+axis).clamp(Vector2(35,64),Vector2(445,230))
		if not boxes.any(func(b):return b.grow(r).has_point(q)):p=q
	return p

func dash():
	if charge>0:return
	charge=1.65
	inv=0.29
	dash_time=0.16
	sound="dash"

func hurt(value,enemy=null):
	if inv>0:return
	var dodge=stats.evasion+(0.75 if moving and "king_of_qin" in ids else 0)
	if rng.randf()<minf(dodge,0.9) or (enemy!=null and enemy.poison>0 and "breaking_bad" in ids and rng.randf()<0.5):
		pop(pos,"闪避","88fff1")
		inv=0.32
		return
	if enemy!=null and enemy.poison>0 and "breaking_bad" in ids:value*=0.8
	if "legendary_gaming" in ids:value*=1.5
	var dmg=maxi(1,roundi(value*stats.damage_taken*(1-stats.damage_reduction)*(1.25 if wound>0 else 1)))
	run.hp-=dmg
	if enemy!=null and "repay_evil_with_kindness" in ids:enemy.hp=minf(enemy.total,enemy.hp+dmg)
	if "revenge" in ids:rage=3
	if "salt_in_the_wound" in ids and (rng.randf()<0.01 or "all_in" in ids):wound=5
	pop(pos,"−%d"%dmg,"ff9688")
	inv=0.58
	shake=0.19
	sound="hit_normal"

func proc(m,kind):
	if m.lock>0 and kind in ["burn","shock"]:return
	if kind=="burn":
		m.stack=mini(5,m.stack+1) if "forest_arson" in ids else 1
	if kind=="ice":
		m.hp-=m.total*0.05
		m.slow=7
		if m.burn>0 and "steam" in ids:
			m.hp-=m.total*0.05
			m.marked=true
	m[kind]=2.0 if kind=="ice" else 5.0
	if m.burn>0 and m.shock>0 and "electric_spark" in ids:
		m.hp-=m.total*(0.05 if m.kind=="stag" else 0.2)
		m.burn=0
		m.shock=0
		m.lock=5
		pop(m.p,"电火花","ffde77")
		record("electric_spark","combo")

func fire(target):
	var base=db.rules.hero
	var atk=stats.attack+base.attack*(run.bonus+run.growth*0.05)
	var rate=stats.attack_speed+base.attack_speed*run.growth*0.01
	if "broaden_horizons" in ids:atk*=1+0.05*(run.step+1)
	if "bull_market_quant" in ids:rate*=1+0.1*mobs.size()
	if rage>0:
		atk*=2
		rate*=2
	if suppress>0:
		atk-=maxf(0,atk-base.attack)/2
		rate-=maxf(0,rate-base.attack_speed)/2
	if "hundred_days_to_exam" in ids and rng.randf()<0.2:run.growth=mini(40,run.growth+1)
	if "market_correction" in ids:atk*=2 if rng.randf()<0.5 else 0
	if ("mentor" in ids and rng.randf()<0.25) or ("student_council_officer" in ids and rng.randf()<0.1) or ("all_in" in ids and ("mentor" in ids or "student_council_officer" in ids)):suppress=5
	delay=1.0/maxf(0.3,rate)
	left=target.p.x<pos.x
	slash=0.18
	sound="attack_shoot"
	shots.append({"p":pos,"target":target,"dmg":atk,"ttl":2.0})

func impact(m,dmg):
	if "carve_the_boat" in ids and rng.randf()<0.2:
		pop(m.p,"落空","ccc3e0")
		return
	hits+=1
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
	pop(m.p,("%d!" if crit else "%d")%dmg,"ffe264" if crit else "fff4d1")
	if crit:sound="hit_crit"
	var map={"ignite":"burn","forest_arson":"burn","envenom":"poison","breaking_bad":"poison","ice_ice_ice":"ice","steam":"ice","electric_shock":"shock"}
	for id in ids:
		if map.has(id) and ("all_in" in ids or rng.randf()<0.5):
			proc(m,map[id])
			record(id,"hit")
		if id=="watermelon_ambush":
			for k in ["poison","shock","ice","burn","slow"]:m[k]=0
			proc(m,["burn","shock","ice","poison"][rng.randi_range(0,3)])
			record(id,"hit")
		if hits%10==0 and id in ["blizzard","rolling_thunder"]:
			for v in mobs:
				if rng.randf()<0.5 or "all_in" in ids:proc(v,"ice" if id=="blizzard" else "shock")
			record(id,"area")

func monster(m,dt):
	for k in ["burn","poison","ice","slow","shock","flash","lock"]:m[k]=maxf(0,m[k]-dt)
	if m.burn<=0:m.stack=0
	var dist=m.p.distance_to(pos)
	m.tick+=dt
	if m.tick>=1:
		m.tick-=1
		var dot=0.02*(m.stack+int(m.poison>0)+int(dist<85 and "heavenly_music" in ids))
		if dot>0:
			m.hp-=m.total*(minf(dot,0.05) if m.kind=="stag" else dot)
			pop(m.p,"灼蚀" if m.stack else "侵蚀","b3ef8f")
	if m.hp<=0 or m.ice>0:return
	var boss=m.kind=="stag"
	if boss and m.hp<=m.total*0.5:
		if not enraged:
			enraged=true
			pop(m.p,"花雨","ffbfac")
		blossom_timer-=dt
		if blossom_timer<=0:
			blossom_timer=2.95
			for j in 3:
				var center=pos if j==0 else Vector2(rng.randi_range(85,395),rng.randi_range(92,211))
				blooms.append({"p":center,"time":1.1+0.18*j})
	var ranged=boss or m.kind in ["shroom","bat","snake"]
	var speed=m.speed*(0.8 if m.slow>0 or m.shock>0 else 1)
	m.moving=false
	if m.warn>0:
		m.warn-=dt
		if m.warn<=0:
			m.cd=(1.55 if ranged else 1.0)*(0.5 if "come_here" in ids else 1)
			if m.marked and rng.randf()<0.2:return
			if ranged:
				var vec=m.p.direction_to(m.aim)
				for a in ([-0.62,-0.31,0,0.31,0.62] if boss else [0]):
					if shots.size()<100:shots.append({"p":m.p,"v":vec.rotated(a)*110,"ttl":4.0,"dmg":m.dmg,"source":m})
			elif dist<37:hurt(m.dmg,m)
		return
	m.cd-=(0.8 if m.shock>0 else 1)*dt
	if m.cd<=0 and dist<(500 if ranged else 26):
		m.warn=0.58 if ranged else 0.34
		m.aim=pos
	elif dist>(106 if ranged else 17):
		var vec=m.p.direction_to(pos)
		var dest=move(m.p,vec*speed*dt,6)
		if dest.distance_to(m.p)<speed*dt*0.8:
			if boxes.is_empty():return
			var b=boxes[0]
			for other in boxes:
				if other.get_center().distance_to(m.p)<b.get_center().distance_to(m.p):b=other
			var delta=m.p-b.get_center()
			var tangent=Vector2(signf(delta.x) if delta.x!=0 else 1,0) if abs(delta.y)>=b.size.y*0.5+5 else Vector2(0,signf(delta.y) if delta.y!=0 else 1)
			dest=move(m.p,tangent*speed*dt,6)
		m.p=dest
		if boss:m.p.y=maxf(134,m.p.y)
		m.moving=true

func tick(dt,axis):
	age+=dt
	for f in fx.duplicate():
		f.ttl-=dt
		if f.ttl<0:fx.erase(f)
	inv-=dt
	charge-=dt
	dash_time-=dt
	delay-=dt
	rage-=dt
	wound-=dt
	suppress-=dt
	slash-=dt
	shake-=dt
	moving=axis.length()>0
	if moving and dash_time<=0:
		direction=axis.normalized()
		if axis.x!=0:left=axis.x<0
	var speed=stats.move_speed
	if "nicotine" in ids and age>=12 and fmod(age,12)<2:speed*=0.5
	pos=move(pos,(direction*390 if dash_time>0 else axis*speed)*dt,7)
	if mobs.is_empty():return
	if floori(age)>floori(age-dt):
		if "boiling_frog" in ids and age<6:run.hp-=stats.max_hp*0.05
		if "perpetual_motion" in ids and not moving:run.hp-=stats.max_hp*0.02
	for zone in blooms.duplicate():
		zone.time-=dt
		if zone.time<=0:
			if pos.distance_to(zone.p)<=34:hurt(18)
			blooms.erase(zone)
			pop(zone.p,"✦","ffacac")
	var nearest=null
	for m in mobs:
		monster(m,dt)
		if m.hp>0 and (nearest==null or pos.distance_to(m.p)<pos.distance_to(nearest.p)):nearest=m
	if nearest!=null and delay<=0 and shots.size()<100:fire(nearest)
	for b in shots.duplicate():
		b.ttl-=dt
		if b.has("target"):
			var m=b.target
			b.p=b.p.move_toward(m.p,340*dt)
			if m.hp<=0:b.ttl=0
			elif b.p.distance_to(m.p)<8:
				impact(m,b.dmg)
				b.ttl=0
		else:
			b.p+=b.v*dt
			if b.p.distance_to(pos)<12:
				hurt(b.dmg,b.source)
				b.ttl=0
			if boxes.any(func(r):return r.has_point(b.p)):b.ttl=0
		if b.ttl<=0:shots.erase(b)
	for m in mobs.duplicate():
		if m.hp<=0:
			mobs.erase(m)
			run.gold+=int(db.rules.drops.kill)*(2 if run.mine else 1)
			if rng.randf()<0.25 or ("legendary_gaming" in ids and rng.randf()<0.05):run.dust+=1
			if m.kind=="stag":run.dust+=4
			pop(m.p,"✦","ffda72")
			sound="explosion"
	if run.hp<=0:
		if "second_life" in ids and not run.life:
			run.life=true
			for k in ["attack","max_hp","move_speed","attack_speed","crit_damage"]:stats[k]*=2
			run.hp=stats.max_hp
			pop(pos,"重生","92fff2")
		else:dead=true
	if mobs.is_empty():
		shots.clear()
		blooms.clear()
