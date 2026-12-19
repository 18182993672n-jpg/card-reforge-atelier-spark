from pathlib import Path
p=Path('Codex/outputs/Glimmer/studio.gd')
s=Path('Codex/outputs/Dusk/studio.gd').read_text('utf8')
def swap(a,b,new):
 global s
 l=s.index(a);r=s.index(b,l)
 s=s[:l]+new+s[r:]
s=s.replace('rng.state=s.random\n\nfunc read_slot','''if s.rev==0 and path=="user://glimmer-v1.":
			for n in 2:
				var previous=read_slot("user://starlight-v1."+str(n))
				if previous.get("rev",0)>s.rev:s=previous
			if s.rev>0:save_state()
		rng.state=s.random
		if s.run:preload("res://atlas.gd").new(s.run.seed,rules.dungeon).attach(s.run)

func read_slot''')
s=s.replace('var old=s.duplicate(true)','var old=s.duplicate(true)\n\tvar stream=rng.state').replace('s=old\n\t\trng.state=s.random','s=old\n\t\trng.state=stream\n\t\tnotice=""')
swap('func roll(card):','func discover', '''func eligible(card,id):
	if id in card.ids:return false
	if id=="tech_bro" and (card.get("expanded",false) or card.ids.size()>=card.get("base",8)+int(rules.bonus_slots)):return false
	for tag in index[id].exclusive_groups:
		for existing in card.ids:
			if existing!="" and tag in index[existing].exclusive_groups:return false
	return true

func roll(card):
	var w=book.roll_weights
	for attempt in 40:
		var p=pick(w.polarity)
		var k=p+pick(w.category_by_polarity[p])
		var a=pool.get(k,[]).filter(func(id):return eligible(card,id))
		if a:return a[rng.randi_range(0,a.size()-1)]
	for k in pool:
		for id in pool[k]:
			if eligible(card,id):return id
	return ""

func limit():
	return int(rules.safe)+rules.risk.size()

func risk(used):
	return rules.risk[used-int(rules.safe)] if used>=rules.safe and used<limit() else 0.0

''')
swap('			var start=c.ids.size()', '		"fail_exam":', '''			c.expanded=true
			for j in int(rules.bonus_slots):
				c.ids.append("")
				c.used.append(0)
			notice="科技哥 · 新增 %d 个槽，点空槽免费初抽"%int(rules.bonus_slots)
''')
swap('func roll_non_meta','func request_type', '''func value(c):
	var cfg=rules.appraisal
	var total=int(rules.blanks[str(c.base)]+cfg.base)
	for id in c.ids:
		if id!="":total+=int(cfg[index[id].polarity])
	return maxi(int(cfg.floor),total)*(2 if "handsome_designer" in c.ids else 1)

''')
s=s.replace('if s.gold>=50:', 'if s.gold>=rules.date:').replace('s.gold-=50','s.gold-=int(rules.date)').replace('c.cost+=50','c.cost+=int(rules.date)').replace('相亲 · 请客花费 50 金币"','相亲 · 请客花费 %d 金币"%int(rules.date)').replace('system()+1800','system()+int(rules.holiday_seconds)')
s=s.replace('d.nonce=rng.state','d.nonce=rng.state\n\t\t\td.origin=cost\n\t\t\td.expanded=false\n\t\t\td.history=[]')
s=s.replace('var i=0\n\t\t\twhile i<mini(arg,d.ids.size()):','var i=0\n\t\t\tvar base_slots=arg\n\t\t\twhile i<base_slots:').replace('put(d,i,id)\n\t\t\t\ti+=1','var was=d.ids.size()\n\t\t\t\tput(d,i,id)\n\t\t\t\tbase_slots+=mini(0,d.ids.size()-was)\n\t\t\t\tif id=="retake_course":break\n\t\t\t\ti+=1')
swap('		"roll":','		"finish":', '''		"first","roll":
			if not d or arg<0 or arg>=d.ids.size():return fail("无效槽位")
			var first=op=="first"
			if first and (d.ids[arg]!="" or arg<d.base or d.used[arg]!=0):return fail("此槽不能初抽")
			if not first and d.ids[arg]=="" and arg>=d.base and d.used[arg]==0:return fail("请先免费初抽")
			var used=d.used[arg]
			if used>=limit():return fail("本槽次数已用尽")
			var cost=0 if first else fee(arg)
			if s.gold<cost:return fail("金币不足，还差 %d 金币"%(cost-s.gold))
			if used>=rules.safe and n!=1:return fail("请确认碎卡风险")
			var id=roll(d)
			if id=="":return fail("没有可用词条")
			var before=value(d)
			var prev=d.ids[arg]
			var bank=s.gold
			s.gold-=cost
			d.cost+=cost
			if used>=rules.safe and rng.randf()<risk(used):
				s.draft={}
				notice="卡牌碎裂，已回收 %d 星砂"%int(rules.shard)
				s.dust+=int(rules.shard)
				return "危险重铸 · 碎裂"
			if not first:d.used[arg]+=1
			put(d,arg,id)
			if not d.has("history"):d.history=[]
			d.history.append({"slot":arg,"old":prev,"new":id,"spent":bank-s.gold,"delta":value(d)-before,"note":notice})
			return ("初抽" if first else "重铸")+" · "+d.title+" · "+index[id].name
''')
s=s.replace('d.state="bag"','d.state="bag"\n\t\t\td.frozen_value=value(d)').replace('c.left=6','c.left=int(rules.replicas)')
swap('			s.bad=false\n			return "出征', '			var gear=get_card(arg.uid)', '''			s.bad=false
			preload("res://atlas.gd").new(s.run.seed,rules.dungeon).attach(s.run)
			return "出征 · "+gear.title
		"checkpoint":
			if not valid_run(arg):return fail("房间进度异常")
			var graph=preload("res://atlas.gd").new(s.run.seed,rules.dungeon)
			var room=graph.rooms[s.run.step]
			if n=="travel":
				if arg.step not in room.doors.values() or s.run.step not in s.run.cleared:return fail("出口尚未开放")
				graph.attach(arg)
			elif arg.step!=s.run.step:return fail("无效房间")
			elif n=="claim":
				if room.mode not in ["cache","shrine"] or arg.step in s.run.claimed:return fail("已经领取")
				arg.claimed.append(arg.step)
			elif n=="clear":
				if arg.step in s.run.cleared:return fail("已清理")
				arg.cleared.append(arg.step)
			else:return fail("无效操作")
			arg.seq+=1
			s.run=arg.duplicate(true)
			return ("抵达 · "+graph.rooms[arg.step].title) if n=="travel" else ""
		"settle":
			if not valid_run(arg) or arg.step!=s.run.step:return fail("已经结算")
			if n not in ["胜利","撤退","失败"] or (n=="胜利" and (s.run.step!=4 or 4 not in s.run.cleared)):return fail("尚未击败鹿王")
''')
s=s.replace('var rate=1.0 if win else 0.5','var rate=1.0 if win else rules.drops.retire')
s+='''
func valid_run(q):
	return not s.run.is_empty() and q.uid==s.run.uid and q.seed==s.run.seed and q.seq==s.run.seq and q.cleared==s.run.cleared and q.claimed==s.run.claimed and q.seen==s.run.seen
'''
p.write_text(s,'utf8')
