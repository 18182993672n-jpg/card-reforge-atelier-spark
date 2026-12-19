extends SceneTree
func _init():
	if not "migration-fixture" in OS.get_environment("APPDATA"):
		quit(1)
		return
	var path="user://starlight-v1."
	var db=preload("res://studio.gd").new(path)
	db.rng.seed=1701
	db.tx("buy",8)
	db.tx("roll",2)
	db.tx("finish")
	db.tx("equip",1)
	db.tx("buy",3)
	db.tx("start")
	var q=db.s.run.duplicate(true)
	q.step=1
	db.tx("checkpoint",q)
	print("old run ",db.s.run," rev ",db.s.rev)
	quit()
