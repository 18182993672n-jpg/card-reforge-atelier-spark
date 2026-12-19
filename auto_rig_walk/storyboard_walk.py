from pathlib import Path
import base64
import json
import shutil
import subprocess
import zipfile
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

BASE = Path(__file__).resolve().parent
SOURCE = Path(r'./local-inputs/input-f65d2b01.png')
OUT = BASE / 'storyboard_result'
OUT.mkdir(exist_ok=True)
FRAMES = OUT / 'frames'
FRAMES.mkdir(exist_ok=True)
TEMP = BASE / 'storyboard_video_frames'
TEMP.mkdir(exist_ok=True)
SIZE = (320, 500)
FRAME_DURATION_MS = 120
CHARACTER_RUNS = [(27, 258), (297, 528), (564, 795), (833, 1064), (1106, 1335), (1374, 1606), (1644, 1877)]
HAT_CENTERS = [142, 412, 679, 948, 1220, 1489, 1760]


def extract():
    source = Image.open(SOURCE).convert('RGBA')
    pixels = np.array(source)
    # Keep the soft silhouette edge; remove faint alpha noise far from the character.
    solid = Image.fromarray((pixels[:, :, 3] > 8).astype(np.uint8)*255)
    near = np.array(solid.filter(ImageFilter.MaxFilter(5))) > 0
    pixels[:, :, 3] = np.where(near, pixels[:, :, 3], 0)
    pixels[pixels[:, :, 3] == 0, :3] = 0
    cleaned = Image.fromarray(pixels)
    frames = []
    for i, center in enumerate(HAT_CENTERS):
        left = round(i*source.width/7)
        right = round((i+1)*source.width/7)
        piece = cleaned.crop((left, 110, right, 610))
        cell = Image.new('RGBA', SIZE)
        cell.alpha_composite(piece, (left-center+160, 0))
        assert not np.array(cell)[:, :15, 3].any()
        assert not np.array(cell)[:, -15:, 3].any()
        cell.save(FRAMES / f'F{i+1:02d}.png')
        frames.append(cell)
    sheet = Image.new('RGBA', (320*7, 500))
    for i, image in enumerate(frames):
        sheet.paste(image, (i*320, 0))
    sheet.save(OUT/'walk_7frames.png')
    frames[0].save(OUT/'idle.png')
    return frames


def backdrop(image):
    bg = Image.new('RGBA', SIZE, '#202b3e')
    return Image.alpha_composite(bg, image).convert('RGB')


def media(frames):
    walk = frames[1:]
    opaque = [backdrop(frame) for frame in walk]
    combined = Image.new('RGB', (320*6, 500))
    for i, frame in enumerate(opaque):
        combined.paste(frame, (320*i, 0))
    palette = combined.quantize(colors=255, method=Image.Quantize.MEDIANCUT)
    converted = [im.quantize(palette=palette, dither=Image.Dither.NONE) for im in opaque]
    converted[0].save(OUT/'walk_storyboard.gif', save_all=True, append_images=converted[1:], duration=FRAME_DURATION_MS, loop=0, disposal=2, optimize=False)
    walk[0].save(OUT/'walk_storyboard_transparent.webp', save_all=True, append_images=walk[1:], duration=FRAME_DURATION_MS, loop=0, lossless=True, method=4)
    for i, frame in enumerate(opaque):
        frame.save(TEMP/f'frame_{i:02d}.png')
    subprocess.run(['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y', '-stream_loop', '7', '-framerate', '25/3', '-i', str(TEMP/'frame_%02d.png'), '-frames:v', '48', '-c:v', 'libx264', '-crf', '17', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', str(OUT/'walk_storyboard.mp4')], check=True)
    labeled = Image.new('RGB', (320*7, 534), '#202b3e')
    for i, image in enumerate(frames):
        labeled.paste(backdrop(image), (320*i, 34))
        ImageDraw.Draw(labeled).text((320*i+14, 12), f'F{i+1}', fill='#f0e1bb')
    labeled.save(OUT/'frame_check.png')


def godot():
    project = OUT/'godot_project'
    project.mkdir(exist_ok=True)
    shutil.copy2(OUT/'walk_7frames.png', project/'walk_7frames.png')
    scenes = ['[gd_scene load_steps=10 format=3]', '[ext_resource type="Texture2D" path="res://walk_7frames.png" id="1"]']
    for i in range(7):
        scenes += [f'[sub_resource type="AtlasTexture" id="Frame_{i+1}"]', 'atlas = ExtResource("1")', f'region = Rect2({320*i}, 0, 320, 500)']
    walk_frames = ', '.join('{"duration": 1.0, "texture": SubResource("Frame_'+str(i)+'")}' for i in range(2, 8))
    scenes += ['[sub_resource type="SpriteFrames" id="SpriteFrames_walk"]', 'animations = [{"frames": [{"duration": 1.0, "texture": SubResource("Frame_1")}], "loop": true, "name": &"idle", "speed": 1.0}, {"frames": ['+walk_frames+'], "loop": true, "name": &"walk", "speed": 8.333333333}]', '[node name="StoryboardWalk" type="Node2D"]', '[node name="Character" type="AnimatedSprite2D" parent="."]', 'position = Vector2(160, 250)', 'sprite_frames = SubResource("SpriteFrames_walk")', 'animation = &"walk"', 'autoplay = "walk"']
    (project/'main.tscn').write_text('\n\n'.join(scenes)+'\n', encoding='utf-8')
    (project/'project.godot').write_text('''config_version=5
[application]
config/name="冒险家分镜走路"
run/main_scene="res://main.tscn"
[display]
window/size/viewport_width=320
window/size/viewport_height=500
window/stretch/mode="canvas_items"
[rendering]
renderer/rendering_method="gl_compatibility"
environment/defaults/default_clear_color=Color(0.1255, 0.1686, 0.2431, 1)
''', encoding='utf-8')


def preview():
    data = ['data:image/png;base64,'+base64.b64encode((FRAMES/f'F{i:02d}.png').read_bytes()).decode('ascii') for i in range(1, 8)]
    template = '''<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>冒险家 · 分镜走路</title>
<style>:root{color-scheme:dark;font-family:system-ui,"Microsoft YaHei",sans-serif;background:#101722;color:#ecf0f7}*{box-sizing:border-box}body{margin:0}main{max-width:900px;padding:32px 24px;margin:auto}h1{font-size:24px;margin:0 0 24px}.layout{display:grid;grid-template-columns:1fr 270px;gap:24px}.stage{display:grid;place-items:center;min-height:550px;background:#202b3e;border:1px solid #344356;border-radius:18px}.stage img{width:320px;height:500px}.controls{padding:24px;background:#192231;border:1px solid #344356;border-radius:18px}h2{font-size:18px;margin-top:0}p{font-size:13px;color:#adbed3;line-height:1.8}label{display:flex;justify-content:space-between;font-size:13px;margin:22px 0 12px}input[type=range]{width:100%;accent-color:#d5b176}select,button{width:100%;padding:11px 12px;background:#28364a;color:#edf0f7;border:1px solid #47566c;border-radius:9px;font:inherit}button{background:#b88d45;color:#171c24;border:0;cursor:pointer;font-weight:600;margin-top:24px}.thumbs{display:flex;gap:10px;justify-content:center;margin-top:20px;flex-wrap:wrap}.thumbs button{width:80px;background:#202b3e;border:1px solid #3b4c62;color:#b9c8da;margin:0;padding:6px}.thumbs button.active{border-color:#d1aa6a}.thumbs img{width:52px;height:82px;display:block;margin:auto}.note{font-size:12px;color:#92a6c1}@media(max-width:680px){main{padding:24px 14px}.layout{grid-template-columns:1fr}.stage{min-height:520px}.controls{padding:22px}.stage img{max-width:100%;height:auto}.thumbs{gap:6px}.thumbs button{width:68px}}
</style><main><h1>冒险家 · 分镜走路</h1><div class="layout"><div class="stage"><img id="character" alt="正面迈步动画"></div><section class="controls"><h2>左右交替迈步</h2><p>按照分镜顺序前伸、抬脚、落下，再换另一侧。保留露鞋底、反向摆臂和衣摆变化。</p><label for="mode">动作</label><select id="mode"><option value="walk">走路 · F2–F7 循环</option><option value="idle">站姿 · F1</option></select><label for="speed">速度 <span id="speedLabel">1.00×</span></label><input id="speed" type="range" min="0.25" max="2" step="0.05" value="1"><label for="frame">当前帧 <span id="frameLabel">F2</span></label><input id="frame" type="range" min="1" max="7" step="1" value="2"><button id="play">暂停</button><p class="note">每帧 120 毫秒，一轮 0.72 秒。点击下方分帧可以暂停查看。</p></section></div><div class="thumbs" id="thumbs"></div><p class="note">使用你提供的七帧分镜切帧播放，角色大小和镜头保持固定。</p></main><script>
const DATA=__DATA__,character=document.getElementById('character'),play=document.getElementById('play'),slider=document.getElementById('frame'),label=document.getElementById('frameLabel'),speed=document.getElementById('speed'),mode=document.getElementById('mode');const pictures=DATA.map(src=>{const image=new Image();image.src=src;return image;});let playing=true,elapsed=0,previous=0,current=1;const buttons=[];
function show(index){current=index;character.src=DATA[index];slider.value=index+1;label.textContent='F'+(index+1);buttons.forEach((b,i)=>b.classList.toggle('active',i===index));}
function pause(){playing=false;play.textContent='播放';}
DATA.forEach((src,i)=>{const button=document.createElement('button');button.innerHTML='<img src="'+src+'" alt="分镜 '+(i+1)+'">F'+(i+1);button.onclick=()=>{pause();show(i);elapsed=Math.max(0,i-1)*120;};document.getElementById('thumbs').append(button);buttons.push(button);});
play.onclick=()=>{playing=!playing;play.textContent=playing?'暂停':'播放';if(playing&&mode.value==='walk'&&current===0)elapsed=0;};slider.oninput=()=>{pause();show(Number(slider.value)-1);elapsed=Math.max(0,current-1)*120;};mode.onchange=()=>{elapsed=0;show(mode.value==='idle'?0:1);};speed.oninput=()=>document.getElementById('speedLabel').textContent=Number(speed.value).toFixed(2)+'×';
function tick(time){if(previous&&playing&&mode.value==='walk'){elapsed+=(time-previous)*Number(speed.value);show(1+Math.floor(elapsed/120)%6);}previous=time;requestAnimationFrame(tick);}show(1);requestAnimationFrame(tick);window.storyboardAPI={show(frame){pause();show(frame-1);return{frame:current+1};},get frame(){return current+1;}};
</script></html>'''
    (OUT/'walk_storyboard.html').write_text(template.replace('__DATA__', json.dumps(data)), encoding='utf-8')


def package():
    metadata = {'source': str(SOURCE), 'method': 'sprite frame animation extracted from the supplied seven-frame storyboard', 'frame_size': {'width': 320, 'height': 500}, 'frame_count': 7, 'idle_frame': 'F01.png', 'walk_order': [2, 3, 4, 5, 6, 7], 'frame_duration_ms': FRAME_DURATION_MS, 'cycle_duration_ms': 720, 'fixed_camera': True, 'uniform_scale': True, 'root_translation': False}
    (OUT/'walk_frames.json').write_text(json.dumps(metadata, ensure_ascii=False, indent=2), encoding='utf-8')
    (OUT/'使用说明.txt').write_text('''这版按你提供的七帧分镜直接切帧制作，动作与分镜一致。
镜头和角色大小固定；两腿前后交替，抬脚时露鞋底，手臂与对侧腿配合摆动。

F1 为站姿，单独保留；走路按 F2→F3→F4→F5→F6→F7→F2 循环。
每帧 120 毫秒，一轮 0.72 秒。时长为制作时选定，参考图本身没有提供帧时长。

walk_storyboard.gif：走路循环预览。
walk_storyboard.mp4：八个循环的视频。
walk_storyboard_transparent.webp：透明背景循环动画。
walk_storyboard.html：浏览器预览，可暂停、调速和逐帧查看。
frames/F01.png 至 F07.png：七张透明 PNG，320×500，统一画布和对齐方式。
walk_7frames.png：七帧透明横排，2240×500。
godot_project/project.godot：Godot 4 的帧动画示例，用 AnimatedSprite2D 播放；包含 idle 和 walk。场景做静态检查，未运行 Godot 引擎验证。

这是使用分镜图片制作的帧动画，并未把原来的单张网格绑定改成可生成鞋底和前后遮挡的骨骼动画。原绑骨的单张纹理缺少这些视角素材；要在骨骼动画中重现同样效果，需要补鞋底、弯腿、前摆手臂的附件或拆分图层。
原压缩包和之前版本保留。
''', encoding='utf-8')
    archive = BASE/'冒险家-分镜走路.zip'
    with zipfile.ZipFile(archive, 'w', compression=zipfile.ZIP_DEFLATED) as z:
        for f in sorted(OUT.rglob('*')):
            if f.is_file():
                z.write(f, Path('冒险家-分镜走路')/f.relative_to(OUT))
    with zipfile.ZipFile(archive) as z:
        assert z.testzip() is None
    print('Storyboard walk package ready', flush=True)


if __name__ == '__main__':
    frames = extract()
    media(frames)
    godot()
    preview()
    package()
