extends SceneTree
func _init():
	if not "migration-fixture" in OS.get_environment("APPDATA"):
		quit(1)
		return
	var g=preload("res://studio.gd").new("user://glimmer-v1.")
	var a=preload("res://trail.gd").new()
	a.boot(g)
	var ok=g.s.run.step==1 and a.mobs and g.s.draft.base==3 and g.s.cards[0].used[2]==1 and a.run.seq==0 and g.s.rev==7
	ok=ok and g.tx("settle",a.run,"撤退") and g.tx("roll",0) and g.tx("finish")
	print("Migrated 0.5 active run + unfinished draft, new revision ",g.s.rev," PASS=",ok)
	quit(0 if ok else 1)
