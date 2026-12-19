from pathlib import Path
import json
p=Path('Codex/outputs/Glimmer')
def data(name):return json.loads((p/'data'/name).read_text('utf-8'))
def write(name,d):(p/'data'/name).write_text(json.dumps(d,ensure_ascii=False,indent=2)+'\n','utf8')
r=data('rules.json')
r.update(safe=3,bonus_slots=3,shard=1,date=50,holiday_seconds=1800,appraisal={'positive':13,'negative':-6,'chaos':7,'base':14,'floor':12},replicas=6)
r['drops'].update(mine=2,cache_dust=2,boss_dust=4,chance=0.25,health=0.5,power=0.5,retire=0.5)
r['hero']['move_speed']=112
r['dungeon']={'templates':[
 [[110,78,44,30],[294,164,44,30],[108,172,24,24],[316,72,24,24]],
 [[88,91,30,82],[330,91,30,82],[176,62,88,24],[175,188,88,24]],
 [[112,65,40,45],[112,167,40,36],[296,65,40,45],[296,167,40,36],[201,122,46,29]],
 [[78,156,98,30],[269,83,93,30],[221,166,24,24],[189,80,24,24]],
 [[115,98,30,30],[150,68,30,30],[268,170,30,30],[303,140,30,30],[102,174,30,30],[316,65,30,30]]],
 'normal':['slime','shroom','wolf'],'mine':['mole','bat','snake','spider'],'ranged':['shroom','bat','snake','stag'],'spawns':[[58,62],[390,62],[58,209],[390,209],[224,114],[224,201],[80,136],[368,136],[170,145],[280,135]],'enemies':[4,5,6],'max_shots':100,'dash':1.65,'mine_hp':1.18,'boss_cap':0.05,'status':{'ignite':'burn','forest_arson':'burn','envenom':'poison','breaking_bad':'poison','ice_ice_ice':'ice','steam':'ice','electric_shock':'shock'}}
write('rules.json',r)
b=data('book.json')
print([(a['id'],a['exclusive_groups'],a['active']) for a in b['affixes'] if a['exclusive_groups']])
print([(a['id'],a['name']) for a in b['affixes'] if a['category']=='meta' and a['active']])
e=p/'export_presets.cfg'
e.write_text(e.read_text('utf8').replace('DuskAtelier','GlimmerAtelier').replace('0.5.0','0.6.0').replace('version/code=5','version/code=6'),'utf8')
w=Path('Codex/work/v6')
(w/'fonts.py').write_text(Path('Codex/work/v5/fonts.py').read_text('utf8').replace('outputs/Dusk','outputs/Glimmer'),'utf8')
(w/'pack.py').write_text(Path('Codex/work/v5/pack.py').read_text('utf8').replace('Dusk','Glimmer'),'utf8')
