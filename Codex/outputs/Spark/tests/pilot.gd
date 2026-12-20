extends RefCounted
const Studio=preload("res://studio.gd")
const Trail=preload("res://trail.gd")
const STEP=1.0/30.0
const SIZES=[3,5,8]

# Room fixtures use ordinary store purchases and enter at the actual door from room 3.
func prepare(chapter,seed_value):
	var db=Studio.new()
	db.rng.seed=seed_value
	db.tx("buy",SIZES[chapter])
	for key in ["fan","ward","dash"]:
		if not db.ingredients(db.s.draft,key).has(-1):
			db.tx("inscribe",key)
			break
	db.tx("finish")
	db.tx("equip",1)
	db.tx("start")
	var run=db.s.run
	run.chapter=chapter
	run.step=4
	run.seen=[0,1,2,3,4]
	run.cleared=[0,1,2,3]
	var map=preload("res://atlas.gd").new(run.seed,db.rules.dungeon,chapter)
	run.entrance=map.rooms[4].doors.find_key(3)
	map.attach(run)
	return db

func drive(a,j):
	var goal=Vector2(224+142*cos(0.049*j),145+70*sin(0.049*j))
	var axis=a.pos.direction_to(goal)
	if a.trap and a.chapter==2:axis=a.pos.direction_to(a.trap.safe) if a.pos.distance_to(a.trap.safe)>9 else Vector2.ZERO
	if j%12==0:a.request_fan()
	if a.charge<=0 and j>32:
		for b in a.shots:
			if b.has("v") and b.p.distance_to(a.pos)<26 and b.v.dot(b.p.direction_to(a.pos))>10:
				a.request_dash(a.pos.direction_to(b.p))
				break
	return axis
