extends SceneTree
func _init():
	var cls=load("res://studio.gd")
	var prev=cls.new("user://stride-v1.")
	if not prev.tx("buy",3) or not prev.tx("roll",0):quit(1);return
	var latest=cls.new("user://opal-v1.")
	if latest.s!=prev.s or not latest.tx("finish"):quit(2);return
	var old=cls.new("user://stride-v1.")
	var now=cls.new("user://opal-v1.")
	print("Migration ",old.s==prev.s and now.s==latest.s and old.s!=now.s)
	quit()
