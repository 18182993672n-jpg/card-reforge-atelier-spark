from pathlib import Path
import json
root=Path("Codex/outputs/Glimmer")
p=root/'art/ruins.gd'
s=p.read_text('utf8')
s=s.replace('var props = boxes.duplicate()','''var corners=[Vector2(24,38),Vector2(424,38),Vector2(23,226),Vector2(425,226)]
	for point in corners:
		for i in range(9,0,-1):
			c.draw_circle(point,10+i*5,Color("0b0c1210"))
		for i in 20:
			var at=point+Vector2(rng.randi_range(-14,14),rng.randi_range(-8,8))
			var tint=p.accent if i%3 else p.growth
			_r(c,at.x,at.y,4,2,p.ink)
			_r(c,at.x,at.y-2,3,3,tint)
			_r(c,at.x+1,at.y-3,2,1,p.shine)
	for x in [55,129,317,391]:
		var y=30
		_r(c,x-9,4,18,30,p.ink)
		_r(c,x-7,5,14,26,p.face)
		_r(c,x-5,6,10,24,p.stone_alt)
		_r(c,x-8,5,16,2,p.light)
		_r(c,x-7,29,14,3,p.bronze)
		if theme=="boss":
			_r(c,x-6,10,12,34,Color("6d2034"))
			for j in 6:_r(c,x-6+j,44+j,12-j*2,1,p.gold)
			_kite(c,x,37,3,p.gold)
		else:
			for j in 6:
				var dx=x-14+rng.randi_range(0,26)
				var length=rng.randi_range(3,13)
				for k in length:
					_r(c,dx,5+k*2,2,3,p.growth)
					if k%2==0:_r(c,dx-1,5+k*2,3,1,p.accent)
	for i in 7:
		_r(c,16,32+i*3,416,3,Color(0.03,0.02,0.08,0.17-i*0.022))
		_r(c,16+i*2,32,2,208,Color(0.03,0.02,0.08,0.12-i*0.015))
		_r(c,430-i*2,32,2,208,Color(0.03,0.02,0.08,0.12-i*0.015))
	var props = boxes.duplicate()''')
s=s.replace('		_prop(c, p, rng, area, theme)','''		for shift in [2,4,6]:
			c.draw_rect(Rect2(area.position+Vector2(-shift,shift),area.size),Color("090d1735"))
		_prop(c, p, rng, area, theme)''')
s=s.replace('var style = rng.randi_range(0, 3)','var style = posmod(int(x+y+h),4) if theme=="forest" else rng.randi_range(0, 3)').replace('var shard_w = maxi(5, w >> 2)','var shard_w = mini(15,maxi(5, w >> 2))')
s=s.replace('var mid = x + (w >> 1)','''if w>34 and h>22:
		for seam in range(x+17,end_x-6,18):
			_r(c,seam,top+2,1,lip-top-2,p.shade)
			_r(c,seam,lip+1,1,end_y-3-lip,p.pit)
			_r(c,seam+1,lip+1,1,end_y-4-lip,p.stone_alt)
		for seam in range(lip+9,end_y-3,10):
			_r(c,x+3,seam,w-6,1,p.pit)
			_r(c,x+3,seam+1,w-6,1,p.stone)
	var mid = x + (w >> 1)''')
s=s.replace('if style == 0 and theme != "boss":','if (style == 0 or (x<=120 and h<=45)) and theme != "boss":')
# Shard tips taper instead of floating rectangular caps.
start=s.index('	var ridge = w >> 1',s.index('func _shard'))
end=s.index('\nfunc ',start)
s=s[:start]+'''	var ridge=w>>1
	for row in h:
		var half=maxi(1,roundi(ridge*minf(1.0,float(row+1)/maxf(3,h*0.37))))
		_r(c,x+ridge-half,y+row,half*2,1,p.ink)
		_r(c,x+ridge-half+1,y+row,half-1,1,p.accent)
		_r(c,x+ridge,y+row,half-1,1,p.growth)
		if row<h*0.68:_r(c,x+ridge-half+1,y+row,1,1,p.shine)
		if row<h*0.34:_r(c,x+ridge,y+row,1,1,Color("ffe0ff"))
''' +s[end:]
p.write_text(s,'utf8')
p=root/'ink.gd'
s=p.read_text('utf8')
s=s.replace('var rel=a.room','''var rel=a.room
	for x in [55,129,317,391]:
		var pt=Vector2(x,23)
		var light=Color("f99341") if not q.mine else Color("cd73ff")
		glow(pt,52+3*sin(t*4+x),light,0.28)
		glow(pt,28,light,0.28)
		rect(x-5,15,10,13,INK)
		rect(x-4,16,8,10,Color("966145"))
		rect(x-3,17,6,8,light)
		rect(x-2,18,4,6,Color("fff2c0"))
		rect(x-6,14,12,2,GOLD)
		rect(x-5,26,10,2,GOLD)
		for k in 4:
			var at=Vector2(x+sin(x+k+t*2)*4,16-fmod(k*5+t*9,19.0))
			rect(at.x,at.y,1,1,BONE)''')
s=s.replace('Vector2(1555,107)','Vector2(1586,100)').replace('1438,18,234,180','1489,18,194,165').replace('var unit=68 if map_open else 26','var unit=82 if map_open else 27')
s=s.replace('var sub="探索 %d / %d"','var sub="探索 %d / %d"').replace('if a.mobs and a.age<3.5','if a.mode=="fight" and a.mobs and a.age<3.5')
s=s.replace('if k=="N":p.y=maxf(p.y,124)','if k=="N":p.y=maxf(p.y,122)\n\t\t\tif k=="S":p.y=minf(p.y,679)')
s=s.replace('elif a.mode=="start":hint=', 'elif a.mode=="start" and a.age<6:hint=')
p.write_text(s,'utf8')
p=root/'data/rules.json'
cfg=json.loads(p.read_text('utf8'))
cfg['dungeon']['spawns'][0:2]=[[58,82],[390,82]]
p.write_text(json.dumps(cfg,indent=2,ensure_ascii=False)+'\n','utf8')
p=root/'main.gd'
s=p.read_text('utf8').replace('db.s.run.entrance="S"','''db.s.run.entrance="S"
	db.s.run.seen=[0,1] if i==1 else [0,1,5,6] if i in [5,6] else [0,1,5,6,2,3,4]''')
s=s.replace('if demo_time<0.43:return','if demo_time<(1.77 if page=="fight" and not map_open and trail.mobs else 0.43):return')
p.write_text(s,'utf8')
