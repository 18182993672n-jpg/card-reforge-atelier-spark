extends SceneTree
const Atlas=preload("res://atlas.gd")
const Trail=preload("res://trail.gd")
const Studio=preload("res://studio.gd")
var issues=0
var templates={}
var checked=0

func check(ok,where):
	checked+=1
	if not ok:
		issues+=1
		printerr("FAIL ",where)

func connected(graph,area):
	var points={}
	for direction in area.doors:
		points[graph.ENTRY[direction].snapped(Vector2(8,8))]=true
	var queue=[points.keys()[0]]
	var reached={queue[0]:true}
	while queue:
		var cell=queue.pop_back()
		points.erase(cell)
		if points.is_empty():return true
		for vec in graph.DIR.values():
			var dest=cell+vec*8
			if not reached.has(dest) and graph.accessible(area,dest,7,false):
				reached[dest]=true
				queue.append(dest)
	return false

func _init():
	var db=Studio.new()
	db.rng.seed=91
	db.tx("buy",5)
	db.tx("finish")
	db.tx("equip",1)
	db.tx("start")
	var cfg=db.rules.dungeon
	for sample in 300:
		var k=sample%100
		var chapter=int(sample/100)
		db.s.run.seed=k
		db.s.run.chapter=chapter
		var graph=Atlas.new(k,cfg,chapter)
		var frontier=[0]
		var visited=[]
		while frontier:
			var node=frontier.pop_back()
			if node in visited:continue
			visited.append(node)
			var room=graph.rooms[node]
			for door in room.doors:
				var dest=room.doors[door]
				check(graph.rooms[dest].doors[graph.REVERSE[door]]==node,"round trip")
				frontier.append(dest)
			var key=str(room.boxes)+str(room.doors.keys())
			if not templates.has(key):
				templates[key]=connected(graph,room)
			check(templates[key],"unreachable door "+key)
			if room.mode not in ["fight","boss"]:continue
			db.s.run.step=node
			for door in room.doors:
				db.s.run.entrance=door
				var a=Trail.new()
				a.boot(db)
				check(a.mobs.size()>0 and graph.accessible(room,a.pos,7,false),"landing")
				for enemy in a.mobs:
					check(graph.accessible(room,enemy.p,6,false) and a.pos.distance_to(enemy.p)>65,"spawn")
				var pos=a.pos
				for i in 18:pos=a.move(pos,graph.DIR[door]*16,7,true)
				check(graph.accessible(room,pos,7,false),"closed gate")
		check(visited.size()==[9,7,8][chapter],"connected graph")
	var g=Atlas.new(1,cfg)
	var r={"boxes":[Rect2(70,30,20,80)]}
	check(not g.clear_line(r,Vector2(32,55),Vector2(130,55)),"horizontal cover")
	check(not g.clear_line(r,Vector2(80,150),Vector2(80,15)),"vertical cover")
	check(not g.clear_line(r,Vector2(10,20),Vector2(150,135)),"diagonal cover")
	check(g.clear_line(r,Vector2(20,130),Vector2(150,130)),"clear path")
	print("3 CHAPTERS x 100 SEEDS, ",templates.size()," LAYOUTS, CHECKS=",checked," FAILED=",issues)
	quit(1 if issues else 0)
