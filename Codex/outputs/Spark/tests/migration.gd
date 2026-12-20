extends SceneTree
const Studio=preload("res://studio.gd")
var failures=0
var checks=0

func check(ok,msg):
	checks+=1
	if not ok:
		printerr("FAIL ",msg)
		failures+=1

func _init():
	# A private subdirectory with real version names keeps the player's saves untouched.
	var dir="user://migration-%d"%Time.get_ticks_usec()
	var folder=ProjectSettings.globalize_path(dir)
	if DirAccess.make_dir_absolute(folder)!=OK:
		quit(1)
		return
	var opal=dir.path_join("opal-v1.")
	var lantern=dir.path_join("lantern-v1.")
	var older=Studio.new(dir.path_join("stride-v1."))
	for i in 10:older.tx("mute")
	var old=Studio.new(opal)
	old.rng.seed=1701
	check(old.tx("buy",8) and old.tx("inscribe","fan"),"old draft")
	var expected=old.s.duplicate(true)
	old.tx("finish")
	var corrupt=FileAccess.open(opal+"1",FileAccess.WRITE)
	corrupt.store_string("partial")
	corrupt.close()
	var db=Studio.new(lantern)
	check(db.s==expected and db.rng.state==expected.random,"prefer valid Opal over older high revision")
	check(db.tx("finish") and db.tx("equip",1) and db.tx("start"),"resume")
	check(Studio.new(opal).s==expected,"no write back")
	var current=Studio.new(lantern)
	check(current.s==db.s and current.s.run.uid==1,"reload run")
	check(current.tx("settle",current.s.run,"撤退"),"settle")
	check(Studio.new(lantern).s==current.s,"new version independent")
	var spark=dir.path_join("spark-v1.")
	var copy=Studio.new(spark)
	check(copy.s==current.s and copy.rng.state==current.s.random,"import Lantern")
	check(copy.tx("setting","tips",0) and copy.tx("setting","bgm",1),"adjust preferences")
	check(Studio.new(lantern).s==current.s and Studio.new(spark).s==copy.s,"isolated settings")
	check(not copy.tx("setting","gold",2) and not copy.tx("setting","motion",7),"setting bounds")
	for file in DirAccess.get_files_at(folder):DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("MIGRATION=",checks," FAILED=",failures)
	quit(int(failures>0))
