extends SceneTree
func _init():
	var g=preload("res://studio.gd").new()
	var state=g.s.duplicate(true)
	for j in range(1710,1810):
		g.s=state.duplicate(true)
		g.rng.seed=j
		g.tx("buy",8)
		var d=g.s.draft
		if d.ids.size()==8 and not d.ids.has("") and g.ingredients(d,"fan").count(-1)==1 and g.ingredients(d,"ward").count(-1)==0 and g.mark_chance(d,2,"fan")>0.1:
			print(j," ",d.ids)
			break
	quit()
