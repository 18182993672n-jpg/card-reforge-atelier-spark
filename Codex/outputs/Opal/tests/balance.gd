extends SceneTree
const Studio=preload("res://studio.gd")
const Trail=preload("res://trail.gd")

func _init():
	var g=Studio.new()
	for size in [3,5,8]:
		var net=0.0
		var loss=0
		var exposure=0.0
		var impossible=0
		var victories=0
		var times=[]
		for i in 500:
			g.rng.seed=1000+i
			g.s.gold=240
			g.s.cards=[]
			g.s.run={}
			g.s.sold=i%5
			g.s.bad=false
			assert(g.tx("buy",size))
			assert(g.tx("finish"))
			var card=g.s.cards[0]
			var offer=g.quote(card,1)
			net+=offer.net
			loss+=int(offer.net<0)
			exposure+=offer.chance
			impossible+=int(g.quote(card,4).chance==0)
			if i>=50:continue
			assert(g.tx("equip",card.uid))
			assert(g.tx("start"))
			g.s.run.step=4
			g.s.run.seen=[0,1,2,3,4]
			var a=Trail.new()
			a.boot(g)
			for step in 1500:
				if a.age>0.7:a.burst()
				a.tick(0.02,Vector2.RIGHT.rotated(step*0.045))
				if a.dead or not a.mobs:break
			if not a.dead and not a.mobs:
				victories+=1
				times.append(a.age)
		times.sort()
		print(size," avgNet=",net/500," loss=",loss," browse=",exposure/500," unreachable2x=",impossible," bossWins=",victories," median=",times[int(times.size()/2)] if times else -1)
	quit()
