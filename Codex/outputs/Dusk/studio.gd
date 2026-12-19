extends RefCounted
# All lasting changes cross one transaction boundary. Keep two verified generations.
var rules = JSON.parse_string(FileAccess.get_file_as_string("res://data/rules.json"))
var book = JSON.parse_string(FileAccess.get_file_as_string("res://data/book.json"))
var pool = {}
var index = {}
var rng = RandomNumberGenerator.new()
var file = ""
var s = {}
var error = ""
var notice = ""
const PEOPLE = ["游侠青禾","药师小满","星象师洛","旅商栗子"]
const CATS = {"stat":"数值","effect":"效果","mechanic":"机制","meta":"场外","fun":"趣味"}
const TYPES = {"positive":"正向","negative":"负面","chaos":"混沌"}

func _init(path=""):
	file=path
	for a in book.affixes:
		index[a.id]=a
		if a.active:
			var key=a.polarity+a.category
			if not pool.has(key): pool[key]=[]
			pool[key].append(a.id)
	rng.randomize()
	s={"rev":0,"gold":int(rules.capital),"dust":0,"next":1,"cards":[],"draft":{},"run":{},"bad":false,"holiday":0,"sold":0,"sales":0,"calls":0,"wins":0,"logs":[],"known":[],"muted":false,"random":rng.state}
	if file!="":
		for n in 2:
			var v=read_slot(file+str(n))
			if v.get("rev",0)>s.rev: s=v
		rng.state=s.random

func read_slot(path):
	if not FileAccess.file_exists(path): return {}
	var bytes=FileAccess.get_file_as_bytes(path)
	if bytes.size()<65 or bytes.slice(0,64).get_string_from_ascii()!=bytes.slice(64).hex_encode().sha256_text():return {}
	var data=bytes_to_var(bytes.slice(64))
	return data if data is Dictionary else {}

func save_state():
	if file=="":return true
	var path=file+str(s.rev%2)
	var f=FileAccess.open(path,FileAccess.WRITE)
	if not f:return false
	var bytes=var_to_bytes(s)
	f.store_buffer(bytes.hex_encode().sha256_text().to_ascii_buffer())
	f.store_buffer(bytes)
	f.close()
	return read_slot(path).get("rev",0)==s.rev

func tx(op,arg=0,num=0):
	var old=s.duplicate(true)
	error=""
	notice=""
	var line=change(op,arg,num)
	if error=="":
		s.rev+=1
		s.random=rng.state
		if line!="":
			s.logs.push_front([Time.get_time_string_from_system(),line,s.gold-old.gold,s.dust-old.dust])
			if s.logs.size()>80:s.logs.pop_back()
		if not save_state():error="存档写入失败，操作已撤回"
	if error!="":
		s=old
		rng.state=s.random
		return false
	return true

func fail(msg):
	error=msg
	return ""

func pick(weights):
	var x=rng.randf()
	for k in weights:
		x-=weights[k]
		if x<=0:return k
	return weights.keys().back()

func roll(card):
	var w=book.roll_weights
	for attempt in 40:
		var p=pick(w.polarity)
		var k=p+pick(w.category_by_polarity[p])
		var a=pool[k].filter(func(id):return not id in card.ids and not (id=="tech_bro" and card.ids.size()>=card.get("base",8)+3))
		if a.size()>0:return a[rng.randi_range(0,a.size()-1)]
	return ""

# Preview uses a private deterministic stream. Merchant rolls cannot reroll it.
func forecast(d,i):
	if not d or i<0 or i>=d.ids.size() or d.used[i]>=6:return ""
	var shared=rng
	rng=RandomNumberGenerator.new()
	rng.seed=hash([d.get("nonce",d.uid),i,d.ids,d.used])
	var choice=roll(d)
	rng=shared
	return choice

func discover(id):
	if id!="" and not s.known.has(id):s.known.append(id)

func put(c,i,id):
	c.ids[i]=id
	discover(id)
	match id:
		"tech_bro":
			var start=c.ids.size()
			for j in 3:
				c.ids.append("")
				c.used.append(0)
			for j in range(start,start+3):
				var extra=roll(c)
				# Bonus sockets are stable, so no nested on-draw effects.
				if extra!="" and index[extra].category=="meta":extra=roll_non_meta(c)
				c.ids[j]=extra
				discover(extra)
			notice="科技哥 · 额外镶入三个稳定词条"
		"fail_exam":
			var other=[]
			for j in c.ids.size():
				if j!=i and c.ids[j]!="":other.append(j)
			if other.size()>0:c.ids[other[rng.randi_range(0,other.size()-1)]]=""
			elif c.ids.size()>1:
				c.ids.remove_at((i+1)%c.ids.size())
				c.used.remove_at((i+1)%c.used.size())
			notice="挂科 · 随机抹去一个词条或空槽"
		"retake_course":
			c.ids.fill("")
			c.ids[i]=id
			c.used.fill(0)
			c.tax=2
			notice="重修 · 其他词条清空，次数重置，费用翻倍"
		"blind_date":
			if s.gold>=50:
				s.gold-=50
				c.cost+=50
				notice="相亲 · 请客花费 50 金币"
			else:
				s.bad=true
				notice="相亲 · 金币不足，下次出征基础属性减半"
		"short_holiday":
			s.holiday=Time.get_unix_time_from_system()+1800
			notice="小长假 · 半小时内来客减少两成"

func roll_non_meta(c):
	for j in 40:
		var id=roll(c)
		if id!="" and index[id].category!="meta":return id
	return ""

func value(c):
	var total=int(rules.blanks[str(c.base)])+14
	for id in c.ids:
		if id!="":total+={"positive":13,"negative":-6,"chaos":7}[index[id].polarity]
	return maxi(12,total)*(2 if "handsome_designer" in c.ids else 1)

func request_type():
	return rules.orders[s.sold%rules.orders.size()]

func matches_order(c):
	return c.ids.any(func(id):return id!="" and index[id].category==request_type())

func amount(c,level):
	return roundi(value(c)*rules.visitors.rates[level])

func fee(i):
	var c=s.draft
	return int(rules.roll*c.tax*(1+c.used[i]))

func get_card(uid):
	for c in s.cards:
		if c.uid==uid:return c
	return {}

func group(state):
	return s.cards.filter(func(c):return c.state==state)

func change(op,arg,n):
	var c=get_card(arg) if arg is int else {}
	var d=s.draft
	if not s.run.is_empty() and op not in ["settle","checkpoint","mute"]:return fail("出征期间锁定")
	match op:
		"mute":
			s.muted=not s.muted
			return ""
		"buy":
			if d or not rules.blanks.has(str(arg)):return fail("先完成手中的卡")
			var cost=int(rules.blanks[str(arg)])
			if cost>s.gold:return fail("金币不足")
			s.gold-=cost
			d={"uid":s.next,"base":arg,"ids":[],"used":[],"state":"draft","cost":cost,"tax":1,"replica":false,"title":["流萤","青枝","晚星","落霞","野蔷薇","银月"][s.next%6]+"之印"}
			s.next+=1
			s.draft=d
			d.nonce=rng.state
			for j in arg:
				d.ids.append("")
				d.used.append(0)
			var i=0
			while i<mini(arg,d.ids.size()):
				var id=roll(d)
				if id=="":return fail("没有可用词条")
				put(d,i,id)
				i+=1
			return "购买 %d 槽卡胚"%arg
		"roll":
			if not d or arg<0 or arg>=d.ids.size() or d.used[arg]>=6:return fail("已达上限")
			var cost=fee(arg)
			if s.gold<cost:return fail("金币不足")
			if d.used[arg]>=3 and n!=1:return fail("请确认碎卡风险")
			s.gold-=cost
			d.cost+=cost
			if d.used[arg]>=3 and rng.randf()<rules.risk[d.used[arg]-3]:
				s.draft={}
				notice="卡牌碎裂，已回收 1 星砂"
				s.dust+=1
				return "危险重铸 · 碎裂"
			var id=forecast(d,arg)
			if id=="":return fail("没有可用词条")
			d.used[arg]+=1
			put(d,arg,id)
			return "重铸 %s · %s"%[d.title,index[id].name]
		"finish":
			if not d:return fail("没有制作中的卡")
			d.state="bag"
			s.cards.push_front(d)
			s.draft={}
			return "封印成卡 · "+d.title
		"list":
			if not c or c.state!="bag" or c.replica or n<0 or n>=5:return fail("无法上架")
			if group("listed").size()>=3:return fail("货架已满")
			c.state="listed"
			c.level=n
			c.price=amount(c,n)
			return "上架 %s · 标价 %d"%[c.title,c.price]
		"remove":
			if not c or c.state not in ["listed","worn"]:return fail("不可取回")
			c.state="bag"
			return "取回 "+c.title
		"equip":
			if not c or c.state!="bag":return fail("此卡不可装备")
			for v in group("worn"):v.state="bag"
			c.state="worn"
			return "装备 "+c.title
		"plate":
			if not c or c.state!="bag" or c.replica or s.dust<rules.drops.plate:return fail("原创卡与 4 星砂可制版")
			s.dust-=int(rules.drops.plate)
			c.state="plate"
			c.left=6
			return "制成母版 · "+c.title
		"copy":
			if not c or c.state!="plate" or c.left<=0 or s.dust<rules.drops.copy:return fail("复刻需要 1 星砂")
			s.dust-=int(rules.drops.copy)
			c.left-=1
			var v=c.duplicate(true)
			v.uid=s.next
			s.next+=1
			v.replica=true
			v.state="bag"
			s.cards.push_front(v)
			if c.left==0:s.cards.erase(c)
			return "复刻 · "+c.title
		"visit":
			s.calls+=1
			return PEOPLE[arg]+" 进店"
		"browse":
			if not c or c.state!="listed":return fail("商品已下架")
			var cfg=rules.visitors
			var likes=cfg.likes[n]
			var liked=c.ids.any(func(id):return id!="" and index[id].category==likes)
			var budget=rng.randi_range(int(cfg.budget[0]),int(cfg.budget[1]))
			var special=matches_order(c)
			if c.price>budget or rng.randf()>cfg.chances[c.level]+(0.26 if liked else 0.0)+(0.25 if special else 0.0):
				notice="再看看吧…"
				return PEOPLE[n]+" 没有买下"+c.title
			var income=c.price+(int(rules.order_bonus) if special else 0)
			s.gold+=income
			s.sales+=income
			s.sold+=1
			s.cards.erase(c)
			notice="成交  +%d"%income
			return PEOPLE[n]+" 买下"+c.title
		"start":
			if group("worn").is_empty():return fail("请先装备一张卡")
			var gear=group("worn")[0]
			gear.state="away"
			s.run={"uid":gear.uid,"seed":rng.randi(),"step":0,"hp":-1,"gold":0,"dust":0,"bad":s.bad,"life":false,"growth":0,"bonus":0,"mine":false}
			s.bad=false
			return "出征 · "+gear.title
		"checkpoint":
			if not s.run or arg.uid!=s.run.uid or arg.step>4 or arg.step!=s.run.step+1:return fail("房间进度异常")
			s.run=arg.duplicate(true)
			return "抵达第 %d 间"%(arg.step+1)
		"settle":
			if not s.run or arg.uid!=s.run.uid or arg.step!=s.run.step:return fail("已经结算")
			if n not in ["胜利","撤退","失败"] or (n=="胜利" and s.run.step!=4):return fail("尚未到达终点")
			var gear=get_card(arg.uid)
			var win=n=="胜利"
			var rate=1.0 if win else 0.5
			if win:s.wins+=1
			if "investment_banker" in gear.ids:rate*=3
			if "bear_market_retailer" in gear.ids:rate*=0.5
			var dust=arg.dust
			if "fundraising" in gear.ids:dust*=5 if win else 0
			s.gold+=int((arg.gold+(rules.drops.win if win else 0))*rate)
			s.dust+=int(dust*rate)
			s.cards.erase(gear)
			s.run={}
			return "出征"+n+" · 消耗"+gear.title
		"aid":
			if s.gold>=rules.blanks["3"] or d or s.cards.any(func(v):return v.state!="plate"):return fail("仍有可用卡牌")
			s.gold+=int(rules.blanks["3"])
			return "公会救济"
	return fail("未知操作")

