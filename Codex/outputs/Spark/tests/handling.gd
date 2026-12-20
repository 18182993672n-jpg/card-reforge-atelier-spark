extends SceneTree
const Pilot=preload("res://tests/pilot.gd")
var pilot=Pilot.new()
var failures=0
var checks=0
func check(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func fight():
	var a=Pilot.Trail.new()
	a.boot(pilot.prepare(2,1705))
	a.pos=Vector2(180,136)
	return a

func distances():
	for fps in [20,24,30,45,60,90,120]:
		var a=fight()
		a.direction=Vector2.LEFT
		var old=a.pos
		check(a.request_dash(Vector2.RIGHT) and not a.request_dash(Vector2.UP),"immediate same-frame direction")
		for i in ceili(fps*0.22):a.tick(1.0/fps,Vector2.ZERO)
		var travel=a.pos-old
		print("DASH fps=",fps," moved=",travel)
		check(absf(travel.x-a.cfg.handling.speed*a.cfg.handling.duration)<0.003 and travel.y==0,"frame independent")
		check(a.inv>0 and a.dashes==1,"invulnerable recovery")
		a.tick(0.09,Vector2.ZERO)
		check(a.inv<=0,"finite window")
	var b=fight()
	b.pos=Vector2(24,140)
	b.dash(Vector2.LEFT)
	for i in 10:b.tick(0.02,Vector2.ZERO)
	check(b.pos.x>=23,"dash cannot leave room")

func timings():
	var a=fight()
	a.charge=0.19
	check(not a.request_dash(Vector2.RIGHT) and not a.queued_dash,"outside buffer")
	a.charge=0.08
	check(a.request_dash(Vector2.RIGHT) and a.queued_dash and not a.dashes,"queue dash")
	for i in 6:a.tick(0.02,Vector2.LEFT)
	check(a.dashes==1 and not a.queued_dash and a.direction==Vector2.RIGHT,"honour buffered input")
	a.cooldown=0.1
	check(a.request_fan() and a.queued_fan,"queue fan")
	for i in 6:a.tick(0.02,Vector2.ZERO)
	check(not a.queued_fan and a.volley==a.fan_size,"one accepted fan")
	a=fight()
	a.cooldown=0.09
	a.charge=0.09
	a.request_dash(Vector2.UP)
	a.request_fan()
	a.clear_inputs()
	for i in 6:a.tick(0.02,Vector2.ZERO)
	check(a.dashes==0 and a.volley==0,"cancel on pause")
	a=fight()
	a.cooldown=3.0
	a.dash(Vector2.UP)
	var hp=a.run.hp
	a.hurt(999)
	a.hurt(300)
	check(a.perfects==1 and a.run.hp==hp and a.absorbed_total==0,"one real dodge per dash")
	check(is_equal_approx(a.cooldown,3.0-a.cfg.handling.perfect_refund),"refund once")
	a.tick(0.17,Vector2.ZERO)
	a.hurt(999)
	check(a.perfects==1 and a.run.hp==hp,"recovery not an extra perfect")
	a.inv=0
	a.ward=2
	a.ids=[]
	a.stats.evasion=0
	a.stats.damage_taken=1
	a.stats.damage_reduction=0
	a.hurt(5)
	check(a.run.hp==hp-3 and a.damage_flash>0 and a.absorbed_total==2,"overflow damage")
	a.charge=0
	var inv=a.inv
	a.dash()
	check(a.inv>=inv,"dash won't shorten existing invulnerability")
	check(a.consume_shake(0.01,0)==Vector2.ZERO,"reduced effects")
	var b=fight()
	b.grace=0
	b.delay=10
	b.dash(Vector2.RIGHT)
	b.shots=[{"p":b.pos+Vector2(12.3,0),"v":Vector2(-110,0),"ttl":1.0,"dmg":8,"source":b.mobs[0]}]
	b.tick(0.05,Vector2.RIGHT)
	check(b.perfects==1 and b.shots.is_empty(),"swept contact between frames")
	b.damage_text(b.mobs[0],4,false)
	b.damage_text(b.mobs[0],7,true)
	check(b.fx.back().n==2 and b.fx.back().sum==11 and b.fx.back().crit,"burst damage total")
	for j in 200:b.cue("hit",b.pos)
	check(b.cues.size()==b.cfg.handling.history,"bounded effects")
	for j in 10:b.tick(0.05,Vector2.ZERO)
	check(not b.cues,"finite effects")

func bosses():
	for chapter in 3:
		var db=pilot.prepare(chapter,[1708,1709,1705][chapter])
		var a=Pilot.Trail.new()
		a.boot(db)
		var watching=0
		var maximum=0
		for j in 900:
			a.advance(Pilot.STEP,pilot.drive(a,j))
			maximum=maxi(maximum,a.shots.size())
			if a.pulse!=null or a.trap or a.blooms:
				var bad=false
				if chapter==0:
					bad=a.pulse!=null and a.pos.distance_to(a.pulse.center)<a.cfg.pulse_radius
					for spot in a.blooms:
						if a.pos.distance_to(spot.p)<=a.cfg.blossom.radius:bad=true
				if chapter==1:
					for area in a.trap.zones:
						if area.has_point(a.pos):bad=true
				if chapter==2:bad=a.pos.distance_to(a.trap.safe)>a.trap.radius
				check(bad==a.threatened(),"warning matches collision")
				watching+=1
			if a.cleared or a.dead or a.error!="":break
		check(maximum>0 and maximum<=a.cfg.max_shots,"projectile limit")
		check(watching>0 and a.cleared and not a.dead and a.error=="","whole encounter")
		check(a.perfects>0 and a.perfects<=a.dashes,"perfect attribution")
		print("CHAPTER ",chapter+1," threats=",watching," peak shots=",maximum," result=",a.trial_result())
func _init():
	distances()
	timings()
	bosses()
	print("HANDLING=",checks," FAILED=",failures)
	quit(int(failures>0))
