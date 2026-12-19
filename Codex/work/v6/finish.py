from pathlib import Path
root=Path("Codex/outputs/Glimmer")
p=root/'ink.gd'
s=p.read_text('utf8').replace('var cut=0.0\n','')
s=s.replace('var pt=f.p*ZOOM+cam-Vector2(76,81+(0.58-f.ttl)*116)','''var rise=141 if a.mode=="boss" and not a.mobs.is_empty() and f.p==a.mobs[0].p else 115
		var pt=f.p*ZOOM+cam-Vector2(76,rise+(0.58-f.ttl)*116)
		if a.mode=="boss" and not a.mobs.is_empty() and f.p.distance_to(a.mobs[0].p)<40:
			pt.x+=166
		if f.label.ends_with("金"):pt.x+=49''').replace('if a.mobs:sub="剩余 %d"%a.mobs.size()','if a.mobs:sub=("双倍金 · %d" if q.mine else "剩余 %d")%a.mobs.size()')
s=s.replace('var hint=""','var hint=""').replace('if loot_timer>0:hint=loot_text','if loot_timer>0:hint=loot_text')
s=s.replace('if k=="W" or k=="E":p.y-=58','if k=="W" or k=="E":p.y-=58\n\t\t\tif k=="N":p.x+=143')
s=s.replace('if a.mode=="boss" and a.mobs:', 'if a.mode=="boss" and a.mobs:')
p.write_text(s,'utf8')
p=root/'main.gd'
s=p.read_text('utf8').replace('		"finish":\n			if transact("finish"):', '''		"finish":
			if db.s.draft and db.s.draft.ids.has("") and not (a is String and a=="empty"):
				confirm="empty"
			elif transact("finish"):''').replace('"risk":command("roll","danger")','"risk":command("roll","danger")\n\t\t\t\t"empty":command("finish","empty")')
s=s.replace('if demo_time<(1.77 if page=="fight" and not map_open and trail.mobs else 0.43):return','if demo_time<(3.18 if page=="fight" and trail.mode=="boss" else (1.63 if page=="fight" and not map_open and trail.mobs else 0.43)):return')
s=s.replace('if page=="fight" and p.x<1130:', 'if page=="fight" and p.x<1130 and drag<0:')
s=s.replace('elif map_open:return','''elif map_open:return
		elif not panel and page=="fight" and not e.echo and e.keycode in [KEY_E,KEY_1,KEY_2]:
			if trail.mode in ["shrine","cache"]:
				command("reward","power" if e.keycode==KEY_2 else "heal")
			elif trail.mode=="boss" and trail.cleared:command("settle","胜利")''')
s=s.replace('if not trail.dead:trail.advance(dt,axis())','if not trail.dead:trail.advance(dt,axis())')
p.write_text(s,'utf8')
p=root/'menus.gd'
s=p.read_text('utf8').replace('{"risk":"冒险重铸？"','{"empty":"保留空槽完成制卡？","risk":"冒险重铸？"').replace('var desc={"risk":','var desc={"empty":"完成后无法再填入词条。取消可返回制卡器，继续处理空槽。","risk":')
s=s.replace('btn(674,722,452,62,"领取公会救济"','btn(684,736,432,58,"领取公会救济"').replace('"制版 · 4 星砂"','"制版 · %d 星砂"%int(db.rules.drops.plate)').replace('"复刻    1 星砂"','"复刻    %d 星砂"%int(db.rules.drops.copy)')
p.write_text(s,'utf8')
p=root/'art/brass.gd'
s=p.read_text('utf8').replace('178, "购买", 25, Color("ffe2a5")','178, ("还差 %d 金币"%(prices[i]-gold)) if short_gold else "购买", 23, Color("ffad96") if short_gold else Color("ffe2a5")')
p.write_text(s,'utf8')
p=root/'art/forge.gd'
s=p.read_text('utf8').replace('var banner="首次抽取" if free else "随机重铸"','var banner="免费初抽" if free else "随机重铸"').replace('var caption=banner+"   ·   %d 金币"%fee','var caption=banner if free else banner+"   ·   %d 金币"%fee').replace('"本槽记录" if last else "抽取概率"','"本槽记录" if last else "基础概率"')
p.write_text(s,'utf8')
p=root/'studio.gd'
s=p.read_text('utf8').replace('if card.get("expanded",false)', 'if card.get("expanded",false)').replace('if id=="tech_bro" and (card.get("expanded",false) or card.ids.size()>=card.get("base",8)+int(rules.bonus_slots)):return false','if id=="tech_bro" and (card.get("expanded",false) or card.ids.size()>card.get("base",8)):return false')
s=s.replace('if s.rev>0:save_state()','if s.rev>0:\n\t\t\t\tif s.run:preload("res://atlas.gd").new(s.run.seed,rules.dungeon).attach(s.run)\n\t\t\t\tsave_state()')
s=s.replace('return fail("原创卡与 4 星砂可制版")','return fail("原创卡与 %d 星砂可制版"%int(rules.drops.plate))').replace('return fail("复刻需要 1 星砂")','return fail("复刻需要 %d 星砂"%int(rules.drops.copy))')
p.write_text(s,'utf8')
p=root/'trail.gd'
s=p.read_text('utf8').replace('var healed=false\n','').replace('var atlas\n','var atlas\n')
s=s.replace('m.hp-=m.total*0.05\n\t\tm.slow=7','m.hp-=m.total*minf(0.05,cfg.boss_cap) if m.kind=="stag" else m.total*0.05\n\t\tm.slow=7')
s=s.replace('var speed=stats.move_speed','var speed=stats.move_speed\n\tif cleared and moving:speed=maxf(145.0,speed)').replace('if "nicotine" in ids and age>=12','if not cleared and "nicotine" in ids and age>=12')
s=s.replace('var nearest=null','var nearest=null').replace('for m in mobs.duplicate():\n\t\tif m.hp<=0:', 'for m in mobs.duplicate():\n\t\tif m.hp<=0:')
p.write_text(s,'utf8')
p=root/'tests/run.gd'
s=p.read_text('utf8').replace('	if not problems:\n		app.command("finish")','	if not problems:\n		app.command("finish")')
p.write_text(s,'utf8')
