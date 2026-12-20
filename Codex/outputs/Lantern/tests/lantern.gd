extends SceneTree

const Studio=preload("res://studio.gd")
var count=0
var failures=0
var path="user://lantern-check-%d."%Time.get_ticks_usec()

func check(ok,msg):
	count+=1
	if not ok:
		printerr("FAIL ",msg)
		failures+=1

func rejected(db,op,arg=0,n=0):
	var before=db.s.duplicate(true)
	var stream=db.rng.state
	check(not db.tx(op,arg,n) and db.s==before and db.rng.state==stream,op+" rolls back")

func slot_test():
	var db=Studio.new(path+"slots")
	db.rng.seed=11
	check(db.tx("buy",3) and db.s.draft.ids[2]=="tech_bro","buy expanded blank")
	db.rng.seed=146
	check(db.tx("first",4),"free draw in middle")
	db.rng.seed=373
	check(db.tx("roll",0) and db.s.draft.ids[0]=="retake_course","retake")
	db.rng.seed=5
	check(db.tx("roll",0) and db.s.draft.ids[0]=="fail_exam","lose empty slot")
	db=Studio.new(db.file)
	var d=db.s.draft
	check(d.original_slots==2 and d.drawn==[3] and d.history[0].slot==3,"shift persisted")
	check(d.used==[1,0,0,0,0] and d.ids.size()==5,"preserved uses")
	rejected(db,"first",3)
	var bank=db.s.gold
	check(db.tx("first",2) and db.tx("first",4) and db.s.gold==bank,"both remaining slots free")
	db.file=""
	d=db.s.draft
	db.remove_empty_slot(d,3)
	check(d.drawn==[2,3] and d.history[0].slot==-1,"deleted history detached")

func cycles():
	var db=Studio.new(path)
	check(db.lantern_order().mark=="fan","first light")
	rejected(db,"accept","ward")
	check(db.tx("accept","fan"),"accept")
	rejected(db,"accept","fan")
	check(db.tx("decline","fan") and db.lantern_goal()=="","decline")
	rejected(db,"decline","fan")
	db.rng.seed=32
	check(db.tx("buy",3) and db.tx("finish") and db.tx("list",1,0),"list normal stock")
	check(db.tx("accept","fan"),"accept with stock")
	db=Studio.new(path)
	check(db.tx("browse",1,0) and db.s.sold==1 and db.lantern_goal()=="fan","ordinary sale keeps contract")
	var ordinary=db.request_type()
	var stage=0
	for key in ["fan","ward","dash"]:
		if stage>0:check(db.tx("accept",key),"next")
		db.rng.seed=1701
		check(db.tx("buy",8) and db.s.draft.goal==key,"buy tracks "+key)
		db=Studio.new(path)
		var uid=db.s.draft.uid
		check(db.tx("inscribe",key) and db.tx("finish"),"seal "+key)
		var card=db.get_card(uid)
		var price=db.value(card)+int(db.rules.order_bonus)
		check(db.tx("equip",uid),"equip")
		rejected(db,"deliver",uid,key)
		check(db.tx("remove",uid) and db.tx("list",uid,0),"list")
		rejected(db,"deliver",uid,key)
		check(db.tx("remove",uid),"take back")
		rejected(db,"deliver",uid,"stale")
		db.file=path+"missing/bad"
		rejected(db,"deliver",uid,key)
		db=Studio.new(path)
		var before=db.s.duplicate(true)
		check(db.tx("deliver",uid,key),"deliver "+key)
		db=Studio.new(path)
		stage+=1
		check(db.s.gold==before.gold+price and db.s.sales==before.sales+price and db.s.sold==before.sold+1,"income once")
		check(db.s.lights.size()==stage and db.s.lights.back().uid==uid and db.s.cards.is_empty() and db.s.logs[0][2]==price,"receipt and inventory")
		check(db.lantern_goal()=="" and db.request_type()==ordinary,"no shelf rotation on special delivery")
		rejected(db,"deliver",uid,key)
	check(not db.lantern_order(),"story complete")
	rejected(db,"accept","fan")
	print("3 SAVED DELIVERIES  gold=",db.s.gold,"  sales=",db.s.sales)

func exclusions():
	var db=Studio.new()
	db.rng.seed=1701
	db.tx("accept","fan")
	db.tx("buy",8)
	db.tx("finish")
	rejected(db,"deliver",1,"fan")
	db.s.gold=0
	db.s.dust=10
	check(db.tx("plate",1) and db.tx("aid") and db.lantern_goal()=="fan","aid with pending order")
	db.s.cards[0].imprint="fan"
	check(db.tx("copy",1),"replica")
	rejected(db,"deliver",1,"fan")
	rejected(db,"deliver",2,"fan")
	check(db.tx("equip",2) and db.tx("start"),"expedition")
	rejected(db,"decline","fan")
	check(db.tx("settle",db.s.run,"撤退") and db.lantern_goal()=="fan","retreat keeps order")

func _init():
	slot_test()
	cycles()
	exclusions()
	for suffix in ["","slots"]:
		for n in 2:DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix+str(n)))
	print("LANTERN=",count," FAILED=",failures)
	quit(int(failures>0))
