extends SceneTree
func _init():
	var g=preload("res://studio.gd").new()
	g.rng.seed=17
	g.tx("buy",3)
	g.tx("finish")
	g.s.cards[0].ids=["","",""]
	g.tx("equip",1)
	g.tx("start")
	g.s.run.step=4
	g.s.run.seen=[0,4]
	for use in [false,true]:
		var times=[]
		for i in 50:
			g.s.run.seed=i
			var a=preload("res://trail.gd").new()
			a.boot(g)
			for j in 1200:
				if use and a.age>0.7:a.burst()
				a.tick(1.0/60,Vector2.RIGHT.rotated(j*0.037))
				if a.dead or not a.mobs:break
			if not a.dead and not a.mobs:times.append(a.age)
		times.sort()
		print("Burst ",use," cleared ",times.size()," median seconds ",times[25] if times.size()>25 else -1)
	quit()
