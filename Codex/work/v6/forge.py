from pathlib import Path
p=Path('Codex/outputs/Glimmer/art/forge.gd')
s=Path('Codex/outputs/Dusk/art/forge.gd').read_text('utf8')
def swap(a,b,new):
 global s
 l=s.index(a);r=s.index(b,l)
 s=s[:l]+new+s[r:]
swap('const JEWELS','const NUMERALS','''const COLORS={"positive":Color("12765e"),"negative":Color("a12e45"),"chaos":Color("69329e")}
''')
swap('func show_ui','func _noise','''func show_ui(c,d):
	var i=c.focus
	var count=d.ids.size()
	var entry=c.db.index.get(d.ids[i],{})
	_cabinet(c)
	_paper(c,Rect2(782,100,1006,682))
	_profile(c,d,count)
	_slots(c,d,d.get("original_slots",d.base),count,i)
	_current(c,entry,i,d)
	_result(c,d,i)

''')
swap('	c.label(181, 127','func _sun','''	c.label(181,129,310,d.title,32,IVORY,0,c.serif)
	c.label(476,129,239,"%d 槽白卡   ·   %d / %d"%( [d.base,count-d.ids.count(""),count] ),20,GOLD,2)
	var price=c.db.value(d)
	var net=price-d.cost
	c.label(181,177,168,"投入  %d"%d.cost,23,IVORY)
	c.label(353,177,156,"估价  %d"%price,23,GOLD)
	c.label(518,177,194,"差额  %+d"%net,23,c.JADE if net>=0 else c.PINK,2)
	var task="委托达成" if c.db.matches_order(d) else "当前委托"
	c.label(181,222,535,"%s    ·    售出%s卡额外获得 %d 金币"%[task,c.db.CATS[c.db.request_type()],c.db.rules.order_bonus],20,c.JADE if c.db.matches_order(d) else Color("cebca3"))

func _slots(c,d,base,count,focus):
	var cols=1 if count<=4 else 2
	var rows=ceili(float(count)/cols)
	var h=(515.0-7*(rows-1))/rows
	var w=729 if cols==1 else 360
	for i in count:
		var x=18+(i%cols)*369
		var y=267+floori(float(i)/cols)*(h+7)
		var r=Rect2(x,y,w if i!=count-1 or count%2==0 else 729,h)
		var a=c.db.index.get(d.ids[i],{})
		var used=d.used[i]
		var selected=i==focus
		var free=c.db.free_slot(d,i)
		var safe=int(c.db.rules.safe)
		var state="安全 %d/%d"%[safe-used,safe]
		var color=c.JADE
		if free:
			state="免费初抽"
			color=GOLD
		elif used>=safe:
			state="危险 %d/%d"%[c.db.limit()-used,c.db.limit()-safe] if used<c.db.limit() else "已用尽"
			color=c.PINK
		_steel(c,r,100+i,selected)
		var top=y+minf(32,h*0.26)
		c.label(x+20,top,157,("附加槽 " if i>=base else "词条 ")+NUMERALS[i],20,GOLD if selected else Color("d4c7c0"))
		c.label(x+r.size.x-157,top,136,state,19,color,2)
		var row_h=minf(52,h*0.44)
		var cy=y+h*0.66
		var cw=r.size.x
		var name_box=Rect2(x+18,cy-row_h/2,cw-149,row_h)
		if a:
			_jewel(c,name_box,COLORS[a.polarity])
			if a.name.length()>10 and cw<500:
				var half=ceili(a.name.length()/2.0)
				c.label(x+23,cy-8,cw-159,a.name.left(half),16,IVORY,1)
				c.label(x+23,cy+8,cw-159,a.name.substr(half),16,IVORY,1)
			else:c.label(x+23,cy,cw-159,a.name,22,IVORY,1)
			var tx=x+cw-120
			_sun(c,Vector2(tx+9,cy-11),7,a.polarity)
			_gear(c,Vector2(tx+9,cy+12),7)
			c.label(tx+29,cy-11,64,c.db.TYPES[a.polarity],17,IVORY)
			c.label(tx+29,cy+12,64,c.db.CATS[a.category],17,IVORY)
		else:
			_rim(c,name_box,5,Color("95744a"))
			c.label(x+23,cy,cw-159,"＋  待抽取" if free else "空槽",20,GOLD,1)
		c.hit(x,y,cw,h,"slot",i)

''')
swap('func _current','func _vortex','''func _current(c,a,i,d):
	_plaque(c,Rect2(814,119,144,54),"词条"+NUMERALS[i],23)
	if a:
		var badge=Rect2(981,121,clampf(_width(c.font,a.name,26)+50,160,743),51)
		_jewel(c,badge,COLORS[a.polarity])
		_light_text(c,badge.grow(-4),a.name,26)
		_paper_text(c,Rect2(839,182,885,91),a.description,26,INK,4)
		if a.flavor_text!="":_paper_text(c,Rect2(845,271,880,39),"“"+a.flavor_text+"”",19,MUTED_INK,2,true)
		_tag(c,Rect2(832,314,127,44),c.db.TYPES[a.polarity],a.polarity,true)
		_tag(c,Rect2(970,314,127,44),c.db.CATS[a.category],"gear",true)
		var without=d.duplicate(true)
		without.ids[i]=""
		_paper_text(c,Rect2(1135,312,586,47),"本槽对当前估价的贡献    %+d 金币"%(c.db.value(d)-c.db.value(without)),22,INK,1,false,HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		_paper_text(c,Rect2(836,191,889,105),"附加槽首次抽取免费，不消耗安全重铸次数。" if c.db.free_slot(d,i) else "此处的词条已被清除，可以花费金币重铸。",25,INK,2)

func _result(c,d,i):
	var used=d.used[i]
	var safe=int(c.db.rules.safe)
	var free=c.db.free_slot(d,i)
	var fee=0 if free else c.db.fee(i)
	var out=used>=c.db.limit()
	var danger=used>=safe and not out
	var last={}
	for rec in d.get("history",[]):
		if rec.slot==i:last=rec
	var banner="首次抽取" if free else "随机重铸"
	var detail="抽取后立即替换本槽，无法撤销。"
	if out:
		banner="已用尽"
		detail="可以选择其他槽位，或完成制卡。"
	elif danger:
		banner="危险重铸"
		detail="本次有 %d%% 概率碎卡，整张卡的所有词条都会失去。"%roundi(c.db.risk(used)*100)
	elif free:detail="首次抽取不消耗金币和次数。"
	_plaque(c,Rect2(832,396,195,48),"本槽记录" if last else "抽取概率",21)
	var weights=c.db.book.roll_weights.polarity
	_paper_text(c,Rect2(1040,396,685,48),"正向 %d%%     负面 %d%%     混沌 %d%%"%[roundi(weights.positive*100),roundi(weights.negative*100),roundi(weights.chaos*100)],21,INK,1,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var r=Rect2(838,455,895,111)
	_frame(c,r,64)
	_vortex(c,r.grow(-14),true)
	var text="未知词条"
	if last:
		var previous=c.db.index.get(last.old,{}).get("name","空槽")
		text=previous+"   →   "+c.db.index[last.new].name
	_light_text(c,Rect2(891,477,794,68),text,28 if last else 33,Color("#ffdaff"))
	var desc="保留现有词条无需花费。"
	if last:desc=last.note if last.note!="" else "上次消耗 %d 金币    ·    估价变化 %+d"%( [last.spent,last.delta] )
	elif free:desc="科技哥增加了三个可用槽位。"
	elif not out:desc="剩余安全重铸 %d 次    ·    本次重铸后余额 %d 金币"%[maxi(0,safe-used),maxi(0,c.db.s.gold-fee)]
	if not out and c.db.s.gold<fee:desc="还差 %d 金币，可以先完成制卡。"%(fee-c.db.s.gold)
	_paper_text(c,Rect2(837,571,897,45),desc,21,MUTED_INK,2)
	_paper_text(c,Rect2(837,620,897,46),detail,23,Color("942b1c") if danger else INK,2)
	var caption=banner+"   ·   %d 金币"%fee
	if out:caption=banner
	if not out and c.db.s.gold>=fee:
		c.btn(832,680,466,81,caption,"first" if free else ("ask" if danger else "roll"),"risk" if danger else 0,c.PINK if danger else GOLD,27)
	else:_plaque(c,Rect2(832,680,466,81),caption,24,false)
	c.btn(1320,680,418,81,"完成制卡","finish",0,c.JADE,28)

''')
swap('func _coin','func _money','')
p.write_text(s,'utf8')
p=p.parent.parent/'studio.gd'
s=p.read_text('utf8').replace('c.expanded=true','c.expanded=true\n\t\t\tc.original_slots=c.ids.size()').replace('func fee(i):','''func free_slot(d,i):
	return d.ids[i]=="" and i>=d.get("original_slots",d.base) and d.used[i]==0

func fee(i):''').replace('if first and (d.ids[arg]!="" or arg<d.base or d.used[arg]!=0):','if first and not free_slot(d,arg):').replace('if not first and d.ids[arg]=="" and arg>=d.base and d.used[arg]==0:','if not first and free_slot(d,arg):')
p.write_text(s,'utf8')
