extends RefCounted
# Room numbers are stable identities. Position, links and cover derive from the expedition seed.
const DIR={"E":Vector2.RIGHT,"N":Vector2.UP,"W":Vector2.LEFT,"S":Vector2.DOWN}
const PITCH=Vector2(560,352)
const CENTER=Vector2(224,136)
const ENTRY={"E":Vector2(410,136),"W":Vector2(38,136),"N":Vector2(224,54),"S":Vector2(224,218)}
const REVERSE={"E":"W","W":"E","S":"N","N":"S"}
const MODES=["start","fight","fight","shrine","boss","fight","cache","fight","cache"]
const NAMES=["星灯前哨","断藤门厅","沉钟回廊","月泉神龛","荆棘王庭","紫晶深矿","矿工密藏","斑驳遗迹","林中宝库"]
var rooms=[]
var cells=[]

func _init(world_seed,config,chapter=0):
	var r=RandomNumberGenerator.new()
	r.seed=world_seed+chapter*131071
	var side=1 if r.randi()%2 else -1
	var bend=r.randi_range(0,1)
	cells=[Vector2(0,0),Vector2(1,0),Vector2(2,0),Vector2(3,0),Vector2(4,0) if not bend else Vector2(3,-side),Vector2(1,side),Vector2(2,side),Vector2(1,-side),Vector2(1,-2*side) if r.randi()%2 else Vector2(2,-side)]
	var links=[[0,1],[1,2],[2,3],[3,4],[1,5],[5,6],[6,2],[1,7],[7,8],[8,2]]
	if chapter>0:
		cells.resize(7)
		links=[[0,1],[1,2],[2,3],[3,4],[1,5],[5,6],[6,2]]
		if chapter==2:
			cells.append(Vector2(3,side))
			links=[[0,1],[1,2],[2,3],[3,4],[1,5],[5,6],[6,7],[7,3]]
	var turn=r.randi_range(0,3)
	for i in cells.size():
		cells[i]=cells[i].rotated(turn*PI/2).round()
		var theme="mine" if i in [5,6] else ("boss" if i==4 else "forest")
		if chapter>0:theme=config.chapters[chapter].theme
		var cover=[]
		if MODES[i]=="fight":
			var layout=config.templates[r.randi_range(0,config.templates.size()-1)]
			var flip=r.randi()%2
			for b in layout:
				cover.append(Rect2(448-b[0]-b[2] if flip else b[0],b[1],b[2],b[3]))
		rooms.append({"cell":cells[i],"theme":theme,"mode":MODES[i],"doors":{},"boxes":cover,"title":NAMES[i] if chapter==0 else config.chapters[chapter].names[i],"style":r.randi()})
	for edge in links:
		var a=edge[0]
		var b=edge[1]
		for k in DIR:
			if cells[b]-cells[a]==DIR[k]:
				rooms[a].doors[k]=b
				rooms[b].doors[REVERSE[k]]=a

func attach(q):
	if not q.has("seen"):
		q.seen=[]
		q.cleared=[]
		q.claimed=[]
		q.entrance=""
		q.seq=0
		for n in range(q.step):
			q.seen.append(n)
			q.cleared.append(n)
			if n==3:q.claimed.append(n)
	if q.step not in q.seen:q.seen.append(q.step)
	q.mine=rooms[q.step].theme=="mine" and rooms[q.step].mode!="boss"

func accessible(room,p,r,open):
	var inside=p.x>=16+r and p.x<=432-r and p.y>=32+r and p.y<=240-r
	if not inside and open:
		if absf(p.y-136)<=32-r:
			inside=(p.x<224 and room.doors.has("W") and p.x>=-165) or (p.x>=224 and room.doors.has("E") and p.x<=613)
		elif absf(p.x-224)<=32-r:
			inside=(p.y<136 and room.doors.has("N") and p.y>=-159) or (p.y>=136 and room.doors.has("S") and p.y<=435)
	if not inside:return false
	for b in room.boxes:
		if b.grow(r).has_point(p):return false
	return true

func crossing(room,p):
	for k in room.doors:
		var relative=p-DIR[k]*PITCH
		if (relative-ENTRY[REVERSE[k]]).dot(DIR[k])>=0:return k
	return ""

func clear_line(room,a,b,pad=1.0):
	var delta=b-a
	for block in room.boxes:
		var r=block.grow(pad)
		var lo=0.0
		var hi=1.0
		for axis in 2:
			if absf(delta[axis])<0.00001:
				if a[axis]<r.position[axis] or a[axis]>r.end[axis]:
					hi=-1
					break
			else:
				var k1=(r.position[axis]-a[axis])/delta[axis]
				var k2=(r.end[axis]-a[axis])/delta[axis]
				lo=maxf(lo,minf(k1,k2))
				hi=minf(hi,maxf(k1,k2))
				if lo>hi:break
		if lo<=hi:return false
	return true

# A visibility graph around expanded corners keeps pursuers from snagging on a pillar.
func waypoint(room,origin,goal):
	if clear_line(room,origin,goal,6.0):return goal
	var nodes=[origin,goal]
	for b in room.boxes:
		var r=b.grow(8)
		for p in [r.position,r.end,Vector2(r.position.x,r.end.y),Vector2(r.end.x,r.position.y)]:
			if accessible(room,p,6,false):nodes.append(p)
	var cost=[0.0]
	var parent=[-1]
	var closed={}
	for j in range(1,nodes.size()):
		cost.append(INF)
		parent.append(-1)
	for j in nodes.size():
		var best=INF
		var curr=-1
		for i in nodes.size():
			if not closed.has(i) and cost[i]<best:
				best=cost[i]
				curr=i
		if curr<0:break
		if curr==1:
			while parent[curr]>0:curr=parent[curr]
			return nodes[curr]
		closed[curr]=true
		for i in range(1,nodes.size()):
			if closed.has(i):continue
			var d=cost[curr]+nodes[curr].distance_to(nodes[i])
			if d<cost[i] and clear_line(room,nodes[curr],nodes[i],5.95):
				cost[i]=d
				parent[i]=curr
	return goal
