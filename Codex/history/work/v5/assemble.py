from pathlib import Path
import json
p=Path('outputs/Dusk')
w=Path('work/v5')
src=Path('outputs/Ember')
def read(name):return (src/name).read_text('utf8')
def put(name,s):(p/name).write_text(s,encoding='utf8')
def cut(s,a,b,t):return s[:s.index(a)]+t+'\n\n'+s[s.index(b,s.index(a)):]
s=read('ink.gd')
s=cut(s,'func prepare():','func rect(',(w/'scene.inc').read_text('utf8'))
s=cut(s,'func card(','func fight_view():','')
s=s.replace('var actors=preload("res://art/actors.gd").new()','').replace('var shop=preload("res://art/shop.gd").new()','').replace('var hero=Vector2(187,193)','var hero=Vector2(45,172)').replace('var back_view=false','var back_view=true')
s=s.replace('hot.append([Rect2(x,y,w,h)','hot.append([Rect2(x+offset,y,w,h)').replace('draw_set_transform(shake,','draw_set_transform(shake+Vector2(180,0),').replace('draw_set_transform(Vector2.ZERO,0,Vector2.ONE)\n	for f in a.fx','scope(180)\n	for f in a.fx')
s=s.replace('actors.actor(self,m.kind','beast.actor(self,m.kind').replace('actors.actor(self,"capy" if "capybara" in a.ids else "hero",a.pos,t,a.moving,a.left,maxf(a.slash*5,0))','''if "capybara" in a.ids:beast.actor(self,"capy",a.pos,t,a.moving,a.left,maxf(a.slash*5,0))
	else:
		draw_set_transform(shake+Vector2(180,0)+a.pos*3,0,Vector2.ONE*2.48)
		folk.actor(self,"hero",Vector2.ZERO,t,a.moving,a.left,maxf(a.slash*5,0),a.moving and a.direction.y< -0.6 and a.slash<=0)
		draw_set_transform(shake+Vector2(180,0),0,Vector2.ONE*3)''').replace('76 if m.kind=="stag" else 35','101 if m.kind=="stag" else 47').replace('["shroom","bat","stag"]','["shroom","bat","stag","snake"]')
put('ink.gd',s)
s=read('main.gd').replace('var target=Vector2.ZERO','').replace('target=Vector2.ZERO','lane.clear()').replace('if page=="fight" and p.x<950:', 'if page=="fight" and p.x<1130:').replace('pad=p\n','pad=p-Vector2(180,0)\n').replace('(e.position-pad)','(e.position-Vector2(180,0)-pad)').replace('((mouse-pad)','((mouse-Vector2(180,0)-pad)').replace('if page=="shop":target=(p/3).clamp(Vector2(28,118),Vector2(452,228))','if page=="shop":lane=nav.path(hero,(p/3).clamp(Vector2(22,55),Vector2(580,243)))')
s=cut(s,'func business(dt):','func _process(delta):',(w/'walk.inc').read_text('utf8'))
s=cut(s,'func _draw():','func preview(dt):','''func _draw():
	hot.clear()
	scope(0)
	if panel=="forge":
		forge_view()
	else:
		if page=="cover":cover()
		elif page=="shop":store_view()
		else:fight_view()
		if panel:
			scope(0)
			rect(0,0,1800,810,Color("100a10a0"))
			scope(180)
			overlay()
	if confirm:
		scope(0)
		rect(0,0,1800,810,Color("100a10a0"))
		scope(180)
		dialog()
	scope(0)
	if ttl>0 and toast!="":
		frame(574,10,652,64,INK,GOLD)
		label(594,42,612,toast,24,BONE,1)
''')
s=cut(s,'			wait=0\n			people.append','		"shop":command("forge")','			wait=0')
s=s.replace('res://../../work/','res://../../work/v5/').replace('"draft":command("finish")','''"draft":command("finish")''').replace('"forge":command("buy",8)','''"forge":
			command("buy",8)
			focus=2''')
s=s.replace('scenery.show','scenery.show').replace('if cmd=="gate"','if cmd=="gate"')
s=s.replace('var before=db.value(db.s.draft)','if not db.s.draft:return\n			var before=db.value(db.s.draft)')
s=s.replace('if db.s.draft and db.notice=="":','if db.s.draft:focus=clampi(focus,0,db.s.draft.ids.size()-1)\n				if db.s.draft and db.notice=="":')
s=s.replace('wait=0.45','wait=0.45').replace('if cmd=="bag" and db.group("listed")','if cmd=="bag" and db.group("listed")')
put('main.gd',s)
s=read('menus.gd')
s=cut(s,'func forge_view():','func affixes(c,editable):','''func forge_view():
	var d=db.s.draft
	if d:
		focus=clampi(focus,0,d.ids.size()-1)
		forge_art.show_ui(self,d,db.forecast(d,focus))
	else:
		brass.purchase(self)
		if db.s.gold<30 and not db.s.cards.any(func(v):return v.state!="plate"):
			btn(674,722,452,62,"领取公会救济","aid",0,GOLD)
	brass.header(self)''')
s=cut(s,'	if editable:\n		card(','	var x=415 if editable else 468','')
s=s.replace('		"forge":forge_view()\n','').replace('发光的制卡台','左侧柜台').replace('新词条会直接覆盖旧词条','刷新后，预览词条会直接覆盖旧词条').replace('点星门出发','点左上蓝门出发')
put('menus.gd',s)
s=read('studio.gd')
s=s.replace('func discover(id):','''# Preview uses a private deterministic stream. Merchant rolls cannot reroll it.
func forecast(d,i):
	if not d or i<0 or i>=d.ids.size() or d.used[i]>=6:return ""
	var shared=rng
	rng=RandomNumberGenerator.new()
	rng.seed=hash([d.get("nonce",d.uid),i,d.ids,d.used])
	var choice=roll(d)
	rng=shared
	return choice

func discover(id):''')
s=s.replace('s.draft=d\n','s.draft=d\n			d.nonce=rng.state\n').replace('			var id=roll(d)\n			if id=="":','			var id=forecast(d,arg)\n			if id=="":')
put('studio.gd',s)
s=read('project.godot').replace('width=1440','width=1800').replace('override=1280','override=1440').replace('override=720','override=648')
put('project.godot',s)
s=read('trail.gd').replace('["mole","bat"] if run.mine else ["slime","shroom"]','["mole","bat","snake","spider"] if run.mine else ["slime","shroom","wolf"]').replace('roster[rng.randi_range(0,1)]','roster[rng.randi_range(0,roster.size()-1)]').replace('elif i==1:kind=roster[1]','elif i<roster.size():kind=roster[i]').replace('["shroom","bat"]','["shroom","bat","snake"]').replace('Vector2(240,124)','Vector2(240,137)').replace('maxf(110,m.p.y)','maxf(134,m.p.y)')
put('trail.gd',s)
j=json.loads(read('data/rules.json'))
j["monster"].update({"snake":[52,28,11],"wolf":[50,54,10],"spider":[55,48,10]})
put('data/rules.json',json.dumps(j,ensure_ascii=False,indent=2))
s=read('export_presets.cfg').replace('0.4.0','0.5.0').replace('version/code=4','version/code=5').replace('StarlitAtelier.','DuskAtelier.')
put('export_presets.cfg',s)
for n in ['fonts','pack','build']:
 ext='.ps1' if n=='build' else '.py'
 script=Path('work/'+n+ext).read_text('utf8').replace('outputs/Ember','outputs/Dusk').replace('StarlitAtelier','DuskAtelier')
 (w/(n+ext)).write_text(script,'utf8')
