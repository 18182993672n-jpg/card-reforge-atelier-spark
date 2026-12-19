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
		back_view=delta.y<-absf(delta.x)*0.5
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
			a.face=step.x<0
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
						say(db.PEOPLE[a.id]+" 买下了"+c.title+"    +%d 金币"%(db.s.gold-previous))
					elif candidates.size()>1:
						a.timer=0.55
						continue
			else:a.line="下次再来"
			a.stage=1
			a.timer=1.15
		else:
			a.stage=2
			walk_to(a,Vector2(612,121))
