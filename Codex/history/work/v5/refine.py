from pathlib import Path
p=Path("outputs/Dusk")
def edit(name,*reps):
 path=p/name
 s=path.read_text('utf8')
 for old,new in reps:
  assert old in s,old
  s=s.replace(old,new)
 path.write_text(s,encoding="utf8")
# Rear hair and collars form one silhouette down to the shoulders.
edit("art/folk.gd",('var crown = -40','var crown = -39'),('	_paint(c, base, left, ink, HAIR[look]', '''	if back:
		_paint(c,base,left,ink,"""
.....##################.....
...##bbddbdddddbdbbbbbb##...
..#bbddffddfddddddbbbbbaa#..
.#abddffddddbdbdbbbbbbbaaa#.
.#abbddddbbbbbbbbbbbdbbbaa#.
#abbdbbbdbbbdbbbbbbbbbbbaaa#
#aabbddbbbbbdbbbbbdbbbbaaaa#
#aaabbbbbbbbbbdbbbbbaabbaaa#
.#aaabbbbbbbbbbbbbbbaabaaa#.
.#aabbbbbbaabbbaabbbaaaaaa#.
..#aaabbbbabbbbaabbaaaaaa#..
...#aaabbaabbbbaabbaaaaa#...
....#aaabaabbbaaabaaaaa#....
.....#aaaaaaaaaaaaaaa##.....
......##aa#aa##a##aa#.......
........##.##.##..##........
.......#FFGGHHHGGGFF#.......
.......#FGGHHHHHHGGF#.......
""",-14,y+2)
	_paint(c, base, left, ink, HAIR[look]'''),('y + 2)\n\n	match look:', 'y + 8)\n\n	match look:'))
f=p/"ink.gd"
s=f.read_text('utf8')
s=s.replace('var back_view=true','var back_view=false').replace('var hero=Vector2(45,172)','var hero=Vector2(46,161)').replace('Vector2(290,195)','Vector2(272,192)').replace('Vector2(316,201)','Vector2(331,200)').replace('Vector2(183,95)','Vector2(184,102)').replace('Vector2(228,193)','Vector2(222,178)').replace('Vector2(352,142)','Vector2(350,136)').replace('Vector2(322,84)','Vector2(322,90)').replace('Vector2(423,230)','Vector2(423,230)')
s=s.replace('var z=1.92 if a.kind=="hero" else 1.64','var z=1.91 if a.kind=="hero" else 1.69').replace('a.walk,a.face,0,a.get','a.walk,a.face,0,a.get')
s=s.replace('var y=p.y-149','var y=p.y-153')
s=s.replace('speech(locals[2].p*3,"最近怎么样？")','speech(locals[2].p*3-Vector2(50,0),"最近怎么样？")')
s=s.replace('var first=db.s.next==1','var first=db.s.next==1')
s=s[:s.index('	for i in 3:\n		var x=[135')]+'''	for emblem in [[139,264,"出征","gate"],[209,416,"制卡台","forge"],[462,670,"货架  %d/3"%stock.size(),"bag"],[1267,568,"账簿","log"]]:
		var title=emblem[2]
		var pos=Vector2(emblem[0],emblem[1])
		var size=23
		var w=font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		draw_string_outline(font,pos+Vector2(-w/2,7),title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,7,Color("160e17"))
		draw_string(font,pos+Vector2(-w/2,7),title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,BONE)
		hit(pos.x-77,pos.y-29,154,58,emblem[3])
''' + s[s.index('	hit(15,32,223,268'):];s=s.replace('	label(1182,548,174,"账簿",24,BONE,1,serif)','').replace('hit(15,32,223,268,"gate")','hit(15,32,223,257,"gate")').replace('hit(20,371,284,253,"forge")','hit(20,306,284,313,"forge")').replace('if people.is_empty() or people[0].p.x>248:', 'if people.is_empty() or people[0].p.x>248:')
s=s.replace('draw_colored_polygon(points,Color("5c3424")','draw_colored_polygon(points.slice(0,8),Color("5c3424")')
s=s.replace('if a.line!="" and a.p.x<520 and a.p.y>65:speech(a.p*3,a.line)','''if a.line!="" and a.p.x<492 and a.p.y>65 and (a.p.x<248 or a.p.x>355 or a.stage==1):speech(a.p*3,a.line)''')
s=s.replace('var p=f.p*3-Vector2(77,95+', 'var p=f.p*3-Vector2(77,(264 if a.mode=="boss" and f.p.y<160 else 95)+').replace('p.y=maxf(p.y,166)','p.y=maxf(p.y,106)')
s=s.replace('for a in crowd:shadow(a.p,9)','''for a in crowd:shadow(a.p,9)
	for light in [Vector2(129,37),Vector2(204,38),Vector2(536,117),Vector2(566,119),Vector2(39,132),Vector2(43,58)]:
		glow(light,49,Color("ffae49") if light.y!=58 else Color("408bff"),0.21 if light.y!=58 else 0.36)
	for i in range(9):
		var fade=Color(0.09,0.04,0.09,0.026)
		rect(0,0,600,2+i*4,fade)
		rect(0,267-i*5,600,3+i*5,fade)
		rect(0,0,5+i*6,270,fade)
		rect(595-i*6,0,5+i*6,270,fade)''')
f.write_text(s,'utf8')
edit("art/forge.gd",('"%d/3" % (3 - used)','("%d/3" % (3 - used) if used<=3 else "险%d" % (6-used))'),('c.label(181, 241, 538, "另有 %d 条词条" % (occupied - shown), 12, Color("#aaa198"))','c.label(479, 126, 237, "共 %d 条词条" % occupied, 18, Color("#bfaaa0"), 2)'),('var r = Rect2(1534, 739, 227, 39)','var r = Rect2(1534, 739, 227, 39)'))
edit("main.gd",('var key=names[demo_step]','var key=names[demo_step]\n	print("frame ",key)'),('if demo:db.rng.seed=108','if demo:db.rng.seed=108'),('		"bag":\n			command("equip")','		"bag":\n			db.s.cards[0].ids[4]="ignite"\n			command("equip")'))
