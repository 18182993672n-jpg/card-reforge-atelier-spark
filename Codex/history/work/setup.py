from pathlib import Path
p=Path('outputs/Ember')
f=p/'project.godot'
f.write_text(f.read_text('utf8').replace('[application]','[application]\nconfig/icon="res://star.svg"'),encoding='utf8')
s=Path("./game/export_presets.cfg").read_text('utf8')
for a,b in [("assets/ui/app_icon.png","star.svg"),("com.cardforge.affixmaster","com.starlit.forge.playtest"),("卡牌词条重铸大师","星灯制卡屋"),("0.3.0-stage3","0.4.0-playtest"),("version/code=3","version/code=4"),("0.3.0.0","0.4.0.0"),('include_filter=""','include_filter="data/*.json"'),('application/modify_resources=true','application/modify_resources=false'),('../build/windows/CardAffixMaster','../StarlitAtelier'),('../build/android/CardAffixMaster','../StarlitAtelier'),("CardForge Studio","Starlit Atelier")]:s=s.replace(a,b)
(p/'export_presets.cfg').write_text(s,'utf8')
