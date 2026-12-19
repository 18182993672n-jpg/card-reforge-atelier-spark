extends SceneTree
func _init():
	var g=preload("res://studio.gd").new()
	var base=g.s.duplicate(true)
	var count=0
	for i in range(1,9000):
		g.s=base.duplicate(true)
		g.rng.seed=i
		g.tx("buy",8)
		var d=g.s.draft
		if d.ids[2]=="second_life" and not "capybara" in d.ids and d.ids.size()==8 and not "" in d.ids and not g.notice:
			var f=g.index[g.forecast(d,2)]
			if f.category!="mechanic":continue
			print(i," ",d.ids.map(func(id):return g.index[id].name)," -> ",f.name," ", f.description)
			count+=1
			if count>=6:break
	quit()
