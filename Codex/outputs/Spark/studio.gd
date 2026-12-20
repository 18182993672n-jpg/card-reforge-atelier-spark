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
		# Import the first version with a valid pair member. Revisions from
		# separate games are not comparable. Never open older slots for writing.
		var versions=["spark-v1.","lantern-v1.","opal-v1.","stride-v1.","prism-v1.","eclipse-v1.","beacon-v1.","aurora-v1.","glimmer-v1.","starlight-v1."]
		var first=versions.find(path.get_file())
		var candidates=[path]
		if first>=0:
			for version in versions.slice(first+1):
				candidates.append(path.get_base_dir().path_join(version))
		for prefix in candidates:
			for n in 2:
				var loaded=read_slot(prefix+str(n))
				if loaded.get("rev",0)>s.rev:s=loaded
			if s.rev>0:
				if s.run:preload("res://atlas.gd").new(s.run.seed,rules.dungeon,s.run.get("chapter",0)).attach(s.run)
				if prefix!=file and not save_state():error="旧版存档已读取，新存档写入失败"
				break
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
	var stream=rng.state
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
		rng.state=stream
		notice=""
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

func eligible(card,id):
	if id in card.ids:return false
	if id=="tech_bro" and (card.get("expanded",false) or card.ids.size()>card.get("base",8)):return false
	for tag in index[id].exclusive_groups:
		for existing in card.ids:
			if existing!="" and tag in index[existing].exclusive_groups:return false
	return true

func category_weights(p,target):
	var cats=book.roll_weights.category_by_polarity[p]
	if not cats.has(target):return cats
	var adjusted=cats.duplicate()
	adjusted[target]*=rules.temper.factor
	var total=0.0
	for key in adjusted:total+=adjusted[key]
	for key in adjusted:adjusted[key]/=total
	return adjusted

# Slot indices for each required ingredient, with -1 for unfilled requirements.
func ingredients(c,key,skip=-1):
	var found=[]
	for tag in rules.inscriptions[key].need:
		var slot=-1
		for i in c.ids.size():
			if i==skip or i in found or c.ids[i]=="":continue
			var a=index[c.ids[i]]
			if tag==a.category or tag==a.polarity:
				slot=i
				break
		found.append(slot)
	return found

func imprint(c):
	var key=c.get("imprint","")
	if key!="" and rules.inscriptions.has(key) and not ingredients(c,key).has(-1):return key
	return ""

func bonus(c,key,base=0):
	return rules.inscriptions[key].value if imprint(c)==key else base

func fan_count(c):
	return volley_size(c.ids)+int(bonus(c,"fan"))

func temper_error(d,i):
	if d.get("tempered",false):return "这张卡已经引导过一次"
	if free_slot(d,i):return "请先免费初抽"
	if d.used[i]>=rules.safe:return "仅可在安全次数内引导"
	if s.gold<fee(i)+rules.temper.extra:return "金币不足"
	return ""

func roll(card,target=""):
	var w=book.roll_weights
	for attempt in 40:
		var p=pick(w.polarity)
		var k=p+pick(category_weights(p,target))
		var a=pool.get(k,[]).filter(func(id):return eligible(card,id))
		if a:return a[rng.randi_range(0,a.size()-1)]
	for k in pool:
		for id in pool[k]:
			if eligible(card,id):return id
	return ""

# Conditional on a surviving draw, mirror roll() without advancing its stream.
var odds_key=[]
var odds_cache={}
func distribution(d,target=""):
	var key=[d.base,d.get("expanded",false),d.ids]
	if key!=odds_key:
		odds_key=key.duplicate(true)
		odds_cache.clear()
	if odds_cache.has(target):return odds_cache[target]
	var weights=book.roll_weights
	var result={}
	var mass=0.0
	for p in weights.polarity:
		var cats=category_weights(p,target)
		for cat in cats:
			var a=pool.get(p+cat,[]).filter(func(id):return eligible(d,id))
			if not a:continue
			var prob=weights.polarity[p]*cats[cat]
			mass+=prob
			for id in a:result[id]=prob/a.size()
	var fallback=pow(clampf(1.0-mass,0,1),40)
	for id in result:result[id]*=(1.0-fallback)/mass
	for k in pool:
		for id in pool[k]:
			if eligible(d,id):
				result[id]=result.get(id,0.0)+fallback
				odds_cache[target]=result
				return result
	odds_cache[target]={}
	return odds_cache[target]

# Evaluate the resulting slots, not merely whether the new affix has a tag.
var forecast_key=[]
var forecasts={}
func mark_chance(d,i,key,guide=""):
	# Keep the whole grid for this draft. Changing slot focus never redraws the pool.
	var stamp=[d.ids,d.used,d.base,d.get("expanded",false),key]
	if stamp!=forecast_key:
		forecast_key=stamp.duplicate(true)
		forecasts.clear()
	var memo=str(i)+"/"+guide
	if forecasts.has(memo):return forecasts[memo]
	var copy={"ids":d.ids.duplicate()}
	var weights=distribution(d,guide)
	var chance=0.0
	for id in weights:
		if id=="retake_course":continue # A single remaining affix cannot fill two slots.
		copy.ids[i]=id
		if ingredients(copy,key).has(-1):continue
		if id!="fail_exam":
			chance+=weights[id]
			continue
		var total=0
		var kept=0
		for j in copy.ids.size():
			if i!=j and copy.ids[j]!="":
				total+=1
				if not ingredients(copy,key,j).has(-1):kept+=1
		if total:chance+=weights[id]*kept/total
	forecasts[memo]=clampf(chance*(1.0-risk(d.used[i])),0,1)
	return forecasts[memo]

func order_advice(d,i,guide=""):
	var rest=0
	var hits=0
	var target=request_type()
	for j in d.ids.size():
		if j!=i and d.ids[j]!="":
			rest+=1
			if index[d.ids[j]].category==target:hits+=1
	var sole=hits==0 and d.ids[i]!="" and index[d.ids[i]].category==target
	var prob=0.0
	var chances=distribution(d,guide)
	for id in chances:
		if index[id].category==target:prob+=chances[id]
		elif hits>0 and id!="retake_course":
			# 挂科 uniformly erases one occupied slot other than the new one.
			prob+=chances[id]*(1.0-1.0/rest if id=="fail_exam" and hits==1 else 1.0)
	var level=rules.visitors.rates.find(1.0)
	var sale=quote(d,level)
	return {"sole":sole,"other":hits,"prob":prob*(1.0-risk(d.used[i])),"sale":sale}

func limit():
	return int(rules.safe)+rules.risk.size()

func risk(used):
	return rules.risk[used-int(rules.safe)] if used>=rules.safe and used<limit() else 0.0

func discover(id):
	if id!="" and not s.known.has(id):s.known.append(id)

# Indices follow the slot when an empty neighbour is removed. Keep the
# spending history of deleted slots, but never display it on another slot.
func remove_empty_slot(c,slot):
	c.ids.remove_at(slot)
	c.used.remove_at(slot)
	if slot<c.get("original_slots",c.base):
		c.original_slots=c.get("original_slots",c.base)-1
	if c.has("drawn"):
		c.drawn.erase(slot)
		for j in c.drawn.size():
			if c.drawn[j]>slot:c.drawn[j]-=1
	for row in c.get("history",[]):
		if row.slot==slot:row.slot=-1
		elif row.slot>slot:row.slot-=1

func put(c,i,id):
	c.ids[i]=id
	discover(id)
	match id:
		"tech_bro":
			c.expanded=true
			c.original_slots=c.ids.size()
			for j in int(rules.bonus_slots):
				c.ids.append("")
				c.used.append(0)
			notice="科技哥 · 新增 %d 个槽，点空槽免费初抽"%int(rules.bonus_slots)
		"fail_exam":
			var other=[]
			for j in c.ids.size():
				if j!=i and c.ids[j]!="":other.append(j)
			if other.size()>0:c.ids[other[rng.randi_range(0,other.size()-1)]]=""
			elif c.ids.size()>1:
				remove_empty_slot(c,(i+1)%c.ids.size())
			notice="挂科 · 随机抹去一个词条或空槽"
		"retake_course":
			c.ids.fill("")
			c.ids[i]=id
			c.used.fill(0)
			c.tax=2
			notice="重修 · 其他词条清空，次数重置，费用翻倍"
		"blind_date":
			if s.gold>=rules.date:
				s.gold-=int(rules.date)
				c.cost+=int(rules.date)
				notice="相亲 · 请客花费 %d 金币"%int(rules.date)
			else:
				s.bad=true
				notice="相亲 · 金币不足，下次出征基础属性减半"
		"short_holiday":
			s.holiday=Time.get_unix_time_from_system()+int(rules.holiday_seconds)
			notice="小长假 · 半小时内来客减少两成"

func value(c):
	if c.has("frozen_value"):return c.frozen_value
	var cfg=rules.appraisal
	var total=int(rules.blanks[str(c.base)]+cfg.base)
	for id in c.ids:
		if id!="":total+=int(cfg[index[id].polarity])
	return maxi(int(cfg.floor),total)*(2 if "handsome_designer" in c.ids else 1)+int(bonus(c,"sale"))

func lantern_order():
	var stage=s.get("lights",[]).size()
	return rules.lanterns[stage] if stage<rules.lanterns.size() else {}

func lantern_goal():
	return s.get("commission","")

func can_deliver(c):
	return c and c.state=="bag" and not c.replica and lantern_goal()!="" and imprint(c)==lantern_goal()

func lantern_price(c):
	return value(c)+int(rules.order_bonus)

func request_type():
	return rules.orders[(s.sold-s.get("lights",[]).size())%rules.orders.size()]

func matches_order(c):
	return c.ids.any(func(id):return id!="" and index[id].category==request_type())

func amount(c,level):
	return roundi(value(c)*rules.visitors.rates[level])

func perk(i):
	return rules.guild[i].value if s.get("guild",0)>i else 0

func interest(c,level,n):
	var cfg=rules.visitors
	var liked=c.ids.any(func(id):return id!="" and index[id].category==cfg.likes[n])
	return clampf(cfg.chances[level]+(cfg.interest if liked else 0.0)+(cfg.commission if matches_order(c) else 0.0),0,1)

func quote(c,level):
	var cfg=rules.visitors
	var asking=amount(c,level)
	var reach=clampf((cfg.budget[1]-asking+1)/(cfg.budget[1]-cfg.budget[0]+1.0),0,1)
	var chance=0.0
	for n in cfg.likes.size():chance+=interest(c,level,n)
	return {"chance":chance*reach/cfg.likes.size(),"net":asking+int(rules.order_bonus if matches_order(c) else 0)-c.cost}

func free_slot(d,i):
	return d.ids[i]=="" and i>=d.get("original_slots",d.base) and d.used[i]==0 and i not in d.get("drawn",[])

func reachable_price(c,ceiling):
	for i in range(ceiling,-1,-1):
		if quote(c,i).chance>0:return i
	return -1

func fee(i):
	var c=s.draft
	var paid=c.get("paid",false) or c.get("history",[]).any(func(row):return row.spent>0)
	return maxi(1,int(rules.roll*c.tax*(1+c.used[i]))-int(0 if paid else perk(0)))

func get_card(uid):
	for c in s.cards:
		if c.uid==uid:return c
	return {}

func group(state):
	return s.cards.filter(func(c):return c.state==state)

func change(op,arg,n):
	var c=get_card(arg) if arg is int else {}
	var d=s.draft
	if not s.run.is_empty() and op not in ["settle","checkpoint","descend","mute","setting"]:return fail("出征期间锁定")
	match op:
		"accept","decline":
			var order=lantern_order()
			if not order or arg!=order.mark:return fail("委托已变化")
			if op=="accept":
				if lantern_goal():return fail("已接下委托")
				s.commission=arg
				return "接下归灯委托 · "+order.title
			if lantern_goal()!=arg:return fail("没有接下委托")
			s.erase("commission")
			return "放弃归灯委托 · "+order.title
		"deliver":
			var order=lantern_order()
			if not order or n!=order.mark or n!=lantern_goal():return fail("委托已变化")
			if not can_deliver(c):return fail("请使用符合刻印的库存原创卡")
			var income=lantern_price(c)
			if not s.has("lights"):s.lights=[]
			s.lights.append({"mark":n,"uid":c.uid,"title":c.title,"income":income,"cost":c.cost})
			s.erase("commission")
			s.cards.erase(c)
			s.gold+=income
			s.sales+=income
			s.sold+=1
			return "守灯人萤 · "+order.title+" · "+c.title+" · 净得 %+d"%(income-c.cost)
		"upgrade":
			var rank=s.get("guild",0)
			if rank>=rules.guild.size() or rank!=arg:return fail("改造阶段已变化")
			var item=rules.guild[rank]
			if s.sold<item.sales or s.wins<item.wins:return fail("尚未达成改造目标")
			if s.gold<item.gold or s.dust<item.dust:return fail("改造资源不足")
			s.gold-=int(item.gold)
			s.dust-=int(item.dust)
			s.guild=rank+1
			notice=item.name+" · "+item.desc
			return "工坊改造 · "+item.name
		"setting":
			if arg not in ["tips","motion","bgm","sfx"] or not n is int or n<0 or n>2:return fail("设置无效")
			if arg=="tips" and n>1:return fail("设置无效")
			s[arg]=n
			return ""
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
			d.origin=cost
			d.expanded=false
			d.history=[]
			if lantern_goal():d.goal=lantern_goal()
			for j in arg:
				d.ids.append("")
				d.used.append(0)
			var i=0
			var base_slots=arg
			while i<base_slots:
				var id=roll(d)
				if id=="":return fail("没有可用词条")
				var was=d.ids.size()
				put(d,i,id)
				base_slots+=mini(0,d.ids.size()-was)
				if id=="retake_course":break
				i+=1
			return "购买 %d 槽卡胚"%arg
		"track":
			if not d or (arg!="" and not rules.inscriptions.has(arg)):return fail("未知刻印")
			d.goal=arg
			return ""
		"inscribe":
			if not d:return fail("没有草稿")
			if arg!="":
				if not rules.inscriptions.has(arg) or ingredients(d,arg).has(-1):return fail("词条组合不足")
			d.imprint=arg
			d.goal=""
			return ""
		"first","roll","temper":
			if not d or arg<0 or arg>=d.ids.size():return fail("无效槽位")
			var guide=op=="temper"
			if guide:
				if n not in rules.orders:return fail("未知类别")
				var reason=temper_error(d,arg)
				if reason!="":return fail(reason)
			var first=op=="first"
			if first and not free_slot(d,arg):return fail("此槽不能初抽")
			if not first and free_slot(d,arg):return fail("请先免费初抽")
			var used=d.used[arg]
			if used>=limit():return fail("本槽次数已用尽")
			var cost=0 if first else fee(arg)+int(rules.temper.extra if guide else 0)
			if s.gold<cost:return fail("金币不足，还差 %d 金币"%(cost-s.gold))
			if used>=rules.safe and n!=1:return fail("请确认碎卡风险")
			var id=roll(d,n if guide else "")
			if id=="":return fail("没有可用词条")
			var before=value(d)
			var prev=d.ids[arg]
			var old_mark=imprint(d)
			if guide:d.tempered=true
			var bank=s.gold
			s.gold-=cost
			d.cost+=cost
			if used>=rules.safe and rng.randf()<risk(used):
				s.draft={}
				notice="卡牌碎裂，已回收 %d 星砂"%int(rules.shard)
				s.dust+=int(rules.shard)
				return "危险重铸 · 碎裂"
			if not first:
				d.paid=true
				d.used[arg]+=1
			else:
				if not d.has("drawn"):d.drawn=[]
				d.drawn.append(arg)
			put(d,arg,id)
			if old_mark!="" and imprint(d)=="":
				d.imprint=""
				notice+=(" · " if notice else "")+rules.inscriptions[old_mark].name+"已失效"
			if not d.has("history"):d.history=[]
			d.last=mini(arg,d.ids.size()-1)
			d.history.append({"slot":d.last,"old":prev,"new":id,"spent":bank-s.gold,"delta":value(d)-before,"note":notice})
			return ("引导重铸" if guide else ("初抽" if first else "重铸"))+" · "+d.title+" · "+index[id].name
		"finish":
			if not d:return fail("没有制作中的卡")
			d.erase("goal")
			d.state="bag"
			d.frozen_value=value(d)
			s.cards.push_front(d)
			s.draft={}
			return "封印成卡 · "+d.title
		"list":
			if not c or c.state!="bag" or c.replica or n<0 or n>=5:return fail("无法上架")
			if group("listed").size()>=3:return fail("货架已满")
			if amount(c,n)>rules.visitors.budget[1]:return fail("超过所有顾客预算，请降低标价")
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
			if not c or c.state!="bag" or c.replica or s.dust<rules.drops.plate:return fail("原创卡与 %d 星砂可制版"%int(rules.drops.plate))
			s.dust-=int(rules.drops.plate)
			c.state="plate"
			c.left=int(rules.replicas)
			return "制成母版 · "+c.title
		"copy":
			if not c or c.state!="plate" or c.left<=0 or s.dust<rules.drops.copy:return fail("复刻需要 %d 星砂"%int(rules.drops.copy))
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
			if n<0 or n>=cfg.likes.size():return fail("无效顾客")
			var budget=rng.randi_range(int(cfg.budget[0]),int(cfg.budget[1]))
			var special=matches_order(c)
			if c.price>budget or rng.randf()>interest(c,c.level,n):
				notice="只带了 %d 金"%budget if c.price>budget else "想找"+CATS[cfg.likes[n]]+"卡，再看看…"
				return PEOPLE[n]+" · "+notice
			var income=c.price+(int(rules.order_bonus) if special else 0)
			s.gold+=income
			s.sales+=income
			s.sold+=1
			s.cards.erase(c)
			if not s.has("patrons"):s.patrons={}
			var visits=s.patrons.get(n,{}).get("count",0)+1
			s.patrons[n]={"count":visits,"title":c.title,"uid":c.uid,"mark":imprint(c)}
			notice="成交  +%d"%income
			return PEOPLE[n]+" 买下"+c.title+" · 盈亏 %+d"%(income-c.cost)
		"start":
			if arg not in [0,1] or (arg==1 and s.wins<1):return fail("通关后解锁夜巡")
			if group("worn").is_empty():return fail("请先装备一张卡")
			var gear=group("worn")[0]
			gear.state="away"
			s.run={"chapter":0,"visited":0,"night":arg==1,"uid":gear.uid,"seed":rng.randi(),"step":0,"hp":-1,"gold":0,"dust":0,"bad":s.bad,"life":false,"growth":0,"bonus":0,"mine":false}
			s.bad=false
			preload("res://atlas.gd").new(s.run.seed,rules.dungeon,s.run.get("chapter",0)).attach(s.run)
			return "出征 · "+gear.title
		"descend":
			if not valid_run(arg) or s.run.step!=4 or 4 not in s.run.cleared or s.run.hp<=0:return fail("尚未通过本幕")
			var next=s.run.get("chapter",0)+1
			if next>=rules.dungeon.chapters.size():return fail("已抵达终点")
			var previous=preload("res://trail.gd").new()
			previous.boot(self)
			var q=s.run
			q.hp=minf(previous.stats.max_hp,q.hp+ceilf(previous.stats.max_hp*rules.dungeon.stage_heal))
			q.visited=q.get("visited",0)+q.seen.size()
			q.erase("earned")
			q.erase("oath")
			q.chapter=next
			q.step=0
			q.seen=[]
			q.cleared=[]
			q.claimed=[]
			q.entrance=""
			q.seq+=1
			preload("res://atlas.gd").new(q.seed,rules.dungeon,next).attach(q)
			return "深入 · "+rules.dungeon.chapters[next].title
		"checkpoint":
			if not valid_run(arg):return fail("房间进度异常")
			if arg.get("seals",[])!=s.run.get("seals",[]):return fail("星印异常")
			var graph=preload("res://atlas.gd").new(s.run.seed,rules.dungeon,s.run.get("chapter",0))
			var room=graph.rooms[s.run.step]
			var chapter=s.run.get("chapter",0)
			if arg.get("oath",-1)!=s.run.get("oath",-1):return fail("寻灯状态异常")
			if arg.has("vow"):
				if n!="claim" or room.mode!="shrine" or arg.vow!=chapter or arg.step not in s.run.cleared:return fail("请在神龛立约")
				arg.erase("vow")
				arg.oath=chapter
			if arg.has("flames") and (n!="clear" or room.mode!="boss" or s.run.get("oath",-1)!=chapter):return fail("寻灯记录异常")
			if n=="travel":
				if room.mode=="boss" or arg.step not in room.doors.values() or s.run.step not in s.run.cleared:return fail("出口尚未开放")
				graph.attach(arg)
			elif arg.step!=s.run.step:return fail("无效房间")
			elif n=="claim":
				if room.mode not in ["cache","shrine"] or arg.step in s.run.claimed:return fail("已经领取")
				if room.mode=="cache":
					var seal=arg.get("choice",-1)
					if seal not in [0,1,2] or arg.step not in s.run.cleared:return fail("请选择星印")
					arg.erase("choice")
					if not arg.has("seals"):arg.seals=[]
					arg.seals.append(seal)
				arg.claimed.append(arg.step)
			elif n=="clear":
				if arg.step in s.run.cleared:return fail("已清理")
				arg.cleared.append(arg.step)
				if room.mode=="boss":
					if arg.get("oath",-1)==chapter:
						var route=rules.dungeon.pilgrimage.routes[chapter]
						var number=arg.get("flames",0)
						if not number is int or number<0 or number>route.path.size():return fail("寻灯数目异常")
						if number==route.path.size():
							arg.gold+=int(route.gold)
							arg.dust+=int(route.dust)
							if not s.has("relays"):s.relays={}
							s.relays[chapter]={"count":s.relays.get(chapter,{}).get("count",0)+1,"title":get_card(arg.uid).title}
							arg.earned=chapter
						arg.erase("flames")
						arg.erase("oath")
					arg.gold+=int(rules.dungeon.chapters[chapter].gold)
					arg.dust+=int(rules.dungeon.chapters[chapter].dust)
					s.deepest=maxi(s.get("deepest",0),chapter+1)
			else:return fail("无效操作")
			arg.seq+=1
			s.run=arg.duplicate(true)
			return ("抵达 · "+graph.rooms[arg.step].title) if n=="travel" else ""
		"settle":
			if not valid_run(arg) or arg.step!=s.run.step:return fail("已经结算")
			if n not in ["胜利","撤退","失败"] or (n=="胜利" and (s.run.step!=4 or 4 not in s.run.cleared)):return fail("尚未击败本幕首领")
			var gear=get_card(arg.uid)
			var win=n=="胜利"
			if win:
				s.wins+=1
				if arg.get("chapter",0)==rules.dungeon.chapters.size()-1:s.finals=s.get("finals",0)+1
			var gain=payout(arg,gear.ids,win)
			s.gold+=gain.gold
			s.dust+=gain.dust
			# Persist only on a successful settlement. Compact card snapshots
			# never become tradeable items or consume replica uses.
			if arg.get("battles",[]):
				var card={}
				for field in ["uid","base","ids","title","cost","replica","imprint"]:
					if gear.has(field):card[field]=gear[field]
				card.state="away"
				var report={"card":card,"battles":arg.battles,"result":n,"gold":gain.gold,"dust":gain.dust,
					"rooms":arg.get("visited",0)+arg.seen.size(),"kills":arg.get("kills",0),"night":arg.get("night",false)}
				if not s.has("reports"):s.reports=[]
				s.reports.push_front(report.duplicate(true))
				while s.reports.size()>int(rules.journal_limit):s.reports.pop_back()
			s.cards.erase(gear)
			s.run={}
			return "出征"+n+" · "+gear.title+" · 探索 %d 房"%(arg.get("visited",0)+arg.seen.size())
		"aid":
			if s.gold>=rules.blanks["3"] or d or s.cards.any(func(v):return v.state!="plate"):return fail("仍有可用卡牌")
			s.gold+=int(rules.blanks["3"])
			return "公会救济"
	return fail("未知操作")


func volley_size(ids):
	var cfg=rules.dungeon
	return mini(int(cfg.fan_cap),int(cfg.fan_base)+ids.size()-ids.count(""))

func valid_run(q):
	return not s.run.is_empty() and q is Dictionary and q.get("chapter",0)==s.run.get("chapter",0) and q.get("visited",0)==s.run.get("visited",0) and q.get("night",false)==s.run.get("night",false) and q.uid==s.run.uid and q.seed==s.run.seed and q.seq==s.run.seq and q.cleared==s.run.cleared and q.claimed==s.run.claimed and q.seen==s.run.seen

func payout(arg,ids,win):
	var rate=1.0 if win else rules.drops.retire
	if "investment_banker" in ids:rate*=3
	if "bear_market_retailer" in ids:rate*=0.5
	var dust=arg.dust
	if "fundraising" in ids:dust*=5 if win else 0
	var night=win and arg.get("night",false)
	if night:dust+=rules.dungeon.hard.dust_bonus*(5 if "fundraising" in ids else 1)
	var gold=int((arg.gold+(rules.drops.win if win else 0)+(rules.dungeon.hard.win_bonus if night else 0))*rate)
	return {"gold":gold,"dust":int(dust*rate)}
