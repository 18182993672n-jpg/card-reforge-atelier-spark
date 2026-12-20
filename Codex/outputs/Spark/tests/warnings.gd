extends SceneTree
const Pilot=preload("res://tests/pilot.gd")
var pilot=Pilot.new()
var passed=0
var failures=0

func check(ok,label):
	if ok:passed+=1
	else:
		printerr("FAIL ",label)
		failures+=1

func arena():
	var a=Pilot.Trail.new()
	a.boot(pilot.prepare(0,1708))
	a.pos=Vector2(160,142)
	a.grace=0
	a.delay=10
	a.pulse_next=1000
	a.mobs[0].ice=5.0
	a.wind=false
	return a

func overlap():
	var a=arena()
	var origin=a.pos
	var far=origin+Vector2(111,0)
	a.pulse={"center":far,"left":0.12}
	a.blooms=[{"p":origin,"time":0.6,"full":1.1},{"p":origin,"time":0.34,"full":1.28}]
	var event=a.warning()
	check(event.kind=="rose" and event.danger and event.time==0.34 and event.full==1.28,"choose first actual threat over safe pulse")
	a.pulse.center=origin
	check(a.warning().kind=="thorn" and a.warning().danger,"thorn sooner")
	a.pulse.left=0.82
	check(a.warning().kind=="rose","bloom sooner")
	a.pulse=null
	a.pos=origin+Vector2(a.cfg.blossom.radius,0)
	check(a.threatened(),"rose includes its rim")
	a.pos.x+=0.01
	check(not a.threatened() and a.warning().time==0.34,"safe until first closure")
	a.blooms.clear()
	check(not a.warning(),"no stale countdown")
	for attack in ["rose","thorn","crush","eclipse"]:
		for inside in [true,false]:
			var b=arena()
			var center=b.pos if inside else b.pos+Vector2(95,0)
			match attack:
				"rose":b.blooms=[{"p":center,"time":0.01,"full":1.1}]
				"thorn":b.pulse={"center":center,"left":0.01}
				"crush":
					b.chapter=1
					b.trap={"time":0.01,"full":1.4,"zones":[Rect2(center-Vector2(26,80),Vector2(52,160))],"damage":10}
				"eclipse":
					b.chapter=2
					b.trap={"time":0.01,"full":2.0,"safe":center,"radius":48,"damage":10}
			var w=b.warning()
			check(w.kind==attack and w.danger==(inside!=(attack=="eclipse")),"zone "+attack)
			b.inv=0
			b.stats.evasion=0
			b.ids=[]
			b.tick(0.02,Vector2.ZERO)
			check((b.inv>0)==w.danger and not b.warning(),"collision and expiry "+attack)

func crossing():
	# Contact in the final milliseconds must register even though dash_time
	# will be zero by the end of the frame. Repeat with and without the wind seal.
	for fps in [20,24,30,45,60,90,120]:
		var dt=1.0/fps
		for seal in [false,true]:
			var a=arena()
			a.wind=seal
			a.dash(Vector2.RIGHT)
			while a.dash_time>dt+0.000001:a.tick(dt,Vector2.ZERO)
			var radius=a.cfg.parry if seal else a.cfg.handling.contact
			var start=a.pos+Vector2(radius+0.05,0)
			a.shots=[{"p":start,"v":Vector2.LEFT*110,"ttl":0.3,"dmg":7,"source":a.mobs[0]}]
			var hp=a.run.hp
			a.tick(dt,Vector2.ZERO)
			check(a.dash_time<0.000001 and a.shots.is_empty() and hp==a.run.hp,"last step contact %d"%fps)
			check(a.perfects==int(not seal) and a.parries==int(seal),"one credit %d"%fps)
			var b=arena()
			b.wind=seal
			b.dash(Vector2.RIGHT)
			b.dash_time=0.002
			b.shots=[{"p":b.pos+Vector2(radius+1.2,0),"v":Vector2.LEFT*110,"ttl":0.3,"dmg":7,"source":b.mobs[0]}]
			b.tick(dt,Vector2.ZERO)
			check(not b.perfects and not b.parries and b.shots.size()==int(seal),"walk after sprint gets no credit %d"%fps)

func legibility():
	var pack=preload("res://art/callouts.gd").new()
	for foot in [Vector2(220,130),Vector2(864,394),Vector2(1490,740)]:
		pack.reset(foot)
		for i in 12:
			var mid=pack.place(foot-Vector2(0,120),108,true)
			var bounds=Rect2(mid-Vector2(62,20),Vector2(124,40))
			check(not pack.hero.intersects(bounds),"caption clears silhouette")
			check(Rect2(19,157,1762,558).encloses(bounds),"caption fits window")
		check(pack.occupied.size()==12,"distinct caption locations")
	for motion in [0,1,2]:
		var a=arena()
		a.db.s.motion=motion
		a.mobs[0].hp=a.mobs[0].total*0.75
		a.tick(0.02,Vector2.ZERO)
		check(a.boss_tail>=0.75 and a.boss_tail<1.0 and (a.boss_tail>0.75)==(motion>0),"hit trail setting")
		for i in 75:a.tick(0.02,Vector2.ZERO)
		check(absf(a.boss_tail-0.75)<0.001,"hit trail settles")

func _init():
	legibility()
	overlap()
	crossing()
	print("WARNINGS=",passed," FAILED=",failures)
	quit(int(failures>0))
