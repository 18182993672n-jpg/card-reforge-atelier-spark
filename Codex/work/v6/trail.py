from pathlib import Path
p=Path('Codex/outputs/Glimmer/trail.gd')
s=Path('Codex/outputs/Dusk/trail.gd').read_text('utf8')
def swap(a,b,new):
 global s
 l=s.index(a);r=s.index(b,l)
 s=s[:l]+new+s[r:]
s=s.replace('var pos=Vector2(240,205)','''var pos=Vector2(224,182)
var atlas
var room
var cfg
var pending=""
var error=""
var healed=false
var grace=0.65
var flash_clear=0.0
var cleared=false
var camera=Vector2.ZERO
var sparks=[]''')
s=s.replace('ids=db.get_card(run.uid).ids','''ids=db.get_card(run.uid).ids
	cfg=db.rules.dungeon
	atlas=preload("res://atlas.gd").new(run.seed,cfg)
	atlas.attach(run)
	room=atlas.rooms[run.step]
	mode=room.mode
	boxes=room.boxes
	pos=atlas.ENTRY.get(run.entrance,Vector2(224,180))
	camera=focus_point()
	cleared=run.step in run.cleared''')
swap('	mode=["start"', '		var hp=spec', '''	if cleared or mode not in ["fight","boss"]:return
	var roster=cfg.mine if run.mine else cfg.normal
	var count=int(cfg.enemies[2 if run.mine else (0 if run.step==1 else 1)])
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
		if mode=="boss":kind="stag"
		var spec=db.rules.monster[kind]
		var p=spawns[i]
''')
s=s.replace('1.18 if run.mine','cfg.mine_hp if run.mine')
swap('func move(p,step,r):','func dash():','''func focus_point():
	# Follow the explorer more closely in the passages, reveal space ahead in the arena.
	var anchor=Vector2(224,128)
	var relative=pos-anchor
	var target=anchor+relative*Vector2(0.53,0.60)
	if pos.x<16 or pos.x>432:target.x=pos.x-clampf(relative.x,-110,110)
	if pos.y<32 or pos.y>240:target.y=pos.y-clampf(relative.y,-42,42)
	return target

func advance(dt,axis):
	error=""
	tick(dt,axis)
	camera=camera.lerp(focus_point(),1.0-exp(-9*dt))
	flash_clear=maxf(0,flash_clear-dt)
	if dead or mobs:return
	if not cleared:
		if not checkpoint("clear",run):return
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
		q.gold+=int(loot.cache)
		q.dust+=int(loot.cache_dust)
	elif choice=="heal":q.hp=minf(stats.max_hp,q.hp+stats.max_hp*loot.health)
	elif choice=="power":q.bonus+=loot.power
	else:return false
	return checkpoint("claim",q)

func move(p,step,r,player=false):
	var steps=maxi(1,ceili(step.length()/4))
	for j in steps:
		for axis in [Vector2(step.x,0),Vector2(0,step.y)]:
			var q=p+axis/steps
			if atlas.accessible(room,q,r,player and cleared and mode!="boss"):p=q
	return p

''')
s=s.replace('charge=1.65','charge=cfg.dash').replace('0.05*(run.step+1)','0.05*run.seen.size()')
s=s.replace('var map={"ignite":"burn","forest_arson":"burn","envenom":"poison","breaking_bad":"poison","ice_ice_ice":"ice","steam":"ice","electric_shock":"shock"}','var map=cfg.status')
s=s.replace('var crit=rng.randf()', 'var crit=rng.randf()')
s=s.replace('var crit=rng.randf()<stats.crit_rate','var crit=rng.randf()<stats.crit_rate')
s=s.replace('var map=cfg.status','var initial=m.hp\n\tvar map=cfg.status')
s=s.replace('func monster(m,dt):','''	if m.kind=="stag":m.hp=maxf(m.hp,initial-m.total*cfg.boss_cap)

func monster(m,dt):''')
s=s.replace('minf(dot,0.05)','minf(dot,cfg.boss_cap)')
s=s.replace('var ranged=boss or m.kind in ["shroom","bat","snake"]','var ranged=m.kind in cfg.ranged\n\tvar visible=atlas.clear_line(room,m.p,pos,2)')
s=s.replace('for a in ([-0.62,-0.31,0,0.31,0.62] if boss else [0]):','''var arc=[0.0]
				if boss:arc=[-0.64,-0.32,0.0,0.32,0.64]
				elif m.kind=="snake":arc=[-0.20,0.0,0.20]
				elif m.kind=="shroom":arc=[-0.11,0.11]
				if boss and enraged:
					for j in 12:arc.append(0.4+j*TAU/12)
				for a in arc:''').replace('elif dist<37:hurt','elif visible and dist<37:hurt')
swap('	if m.cd<=0 and dist<','func tick(dt,axis):','''	if m.cd<=0 and visible and dist<(440 if ranged else 26):
		m.warn=0.65 if ranged else 0.36
		m.aim=pos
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

''')
s=s.replace('age+=dt','''if dead:return
	age+=dt
	for v in sparks.duplicate():
		v.life-=dt
		v.p+=v.vel*dt
		v.vel*=exp(-6*dt)
		if v.life<=0:sparks.erase(v)''')
s=s.replace('else axis*speed)*dt,7)','else axis*speed)*dt,7,true)').replace('if mobs.is_empty():return','if mobs.is_empty() or age<grace:return')
s=s.replace('if m.hp>0 and (nearest','if m.hp>0 and atlas.clear_line(room,pos,m.p,2) and (nearest').replace('shots.size()<100','shots.size()<cfg.max_shots')
s=s.replace('b.ttl-=dt','b.ttl-=dt\n\t\tvar from=b.p').replace('if m.hp<=0:b.ttl=0','if m.hp<=0 or not atlas.clear_line(room,from,b.p,1.5):b.ttl=0')
s=s.replace('if b.p.distance_to(pos)<12:', 'if not atlas.accessible(room,b.p,2,false) or not atlas.clear_line(room,from,b.p,2):b.ttl=0\n\t\t\telif b.p.distance_to(pos)<12:').replace('			if boxes.any(func(r):return r.has_point(b.p)):b.ttl=0','')
s=s.replace('run.gold+=int(db.rules.drops.kill)*(2 if run.mine else 1)','''var income=int(db.rules.drops.kill)*(int(db.rules.drops.mine) if run.mine else 1)
			run.gold+=income
			for j in 12:
				sparks.append({"p":m.p-Vector2(0,10),"vel":Vector2.RIGHT.rotated(TAU*j/12)*randf_range(64,153),"life":0.38})''')
s=s.replace('rng.randf()<0.25 or ("legendary','rng.randf()<db.rules.drops.chance or ("legendary').replace('run.dust+=4','run.dust+=int(db.rules.drops.boss_dust)').replace('pop(m.p,"✦","ffda72")','pop(m.p,"+%d 金"%income,"ffda72")')
s=s.replace('var from=b.p','var origin=b.p').replace('room,from,b.p','room,origin,b.p')
p.write_text(s,'utf8')
