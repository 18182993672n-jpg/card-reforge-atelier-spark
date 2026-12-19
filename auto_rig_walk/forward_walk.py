from pathlib import Path
import copy
import json
import math
import re
import shutil
import subprocess
import zipfile
import numpy as np
from PIL import Image, ImageDraw
import inspect_and_animate as a

OUT = a.BASE / 'forward_result'
OUT.mkdir(exist_ok=True)
TEMP = a.BASE / 'forward_video_frames'
TEMP.mkdir(exist_ok=True)
DURATION = 3.6
SIZE = (640, 880)
OFFSET = np.array([160., -50.56])
TIMES = [round(i/50, 6) for i in range(181)]


def progress(t):
    t = min(max(t, 0), DURATION)
    step = min(5, int(t/.6))
    fraction = min(1, (t-step*.6)/.6)
    return (step + fraction*fraction*(3-2*fraction))/6


def pose(t):
    p = a.gait(t % 1.2)
    q = progress(t)
    scale = .65 + .30*q
    root = p['root']
    root['x'] *= scale
    root['y'] = root['y']*scale + 210*q
    root['scaleX'] = scale
    root['scaleY'] = scale
    return p


def world(p):
    result = []
    for bone in a.BONES:
        rest = bone['rest']
        d = p.get(bone['name'], {})
        m = a.matrix(rest['x'] + d.get('x', 0), rest['y'] + d.get('y', 0), rest['rotation'] + d.get('rotation', 0))
        m[:, 0] *= d.get('scaleX', 1)
        m[:, 1] *= d.get('scaleY', 1)
        if bone['parentId']:
            m = result[a.IDS[bone['parentId']]] @ m
        result.append(m)
    return np.array(result)


POSES = [pose(t) for t in TIMES]


def background(t):
    im = Image.new('RGBA', SIZE, '#202b3e')
    d = ImageDraw.Draw(im)
    d.rectangle((0, 280, 640, 880), fill='#222f42')
    for x in range(-1280, 1921, 320):
        d.line([(320, 280), (x, 880)], fill='#34465c', width=1)
    for y in (340, 388, 444, 506, 576, 654, 740, 834):
        d.line([(0, y), (640, y)], fill='#34465c', width=1)
    q = progress(t)
    scale = .65 + .30*q
    ground = 380 + 210*q + 203.44*scale
    d.ellipse((320-113*scale, ground-3, 320+113*scale, ground+20*scale), fill='#162133')
    return im


def render(t):
    matrices = world(pose(t))
    frame, vertices = a.raster(a.deform(matrices), size=SIZE, offset=OFFSET)
    clean = Image.alpha_composite(background(t), frame).convert('RGB')
    return frame, clean, matrices


def skeleton(im, matrices):
    d = ImageDraw.Draw(im)
    for i, bone in enumerate(a.BONES):
        start = matrices[i, :2, 2] + OFFSET
        end = (matrices[i] @ np.array([bone['length'], 0, 1]))[:2] + OFFSET
        d.line([tuple(start), tuple(end)], fill=bone['color'], width=2)
        d.ellipse((start[0]-3, start[1]-3, start[0]+3, start[1]+3), fill=bone['color'])
    return im


def export_data():
    clip = {'bones': {}}
    rig = copy.deepcopy(a.RIG)
    rig_clip = {'id': 'walk_forward', 'duration': DURATION, 'loop': False, 'footIk': False, 'ease': 'linear', 'tracks': []}
    for bone in rig['bones']:
        bone['pose'] = copy.deepcopy(bone['rest'])
    for name in POSES[0]:
        track, rt = {}, {'boneId': a.BONES[a.NAMES[name]]['id']}
        if 'rotation' in POSES[0][name]:
            track['rotate'] = [{'time': t, 'angle': round(-p[name]['rotation'], 6)} for t, p in zip(TIMES, POSES)]
            rt['rotate'] = [{'time': t, 'rotation': round(p[name]['rotation'], 6), 'ease': 'linear'} for t, p in zip(TIMES, POSES)]
        if 'y' in POSES[0][name]:
            track['translate'] = [{'time': t, 'x': round(p[name]['x'], 6), 'y': round(-p[name]['y'], 6)} for t, p in zip(TIMES, POSES)]
            rt['translate'] = [{'time': t, 'x': round(p[name]['x'], 6), 'y': round(p[name]['y'], 6), 'ease': 'linear'} for t, p in zip(TIMES, POSES)]
        if 'scaleX' in POSES[0][name]:
            track['scale'] = [{'time': t, 'x': round(p[name]['scaleX'], 6), 'y': round(p[name]['scaleY'], 6)} for t, p in zip(TIMES, POSES)]
        clip['bones'][name] = track
        rig_clip['tracks'].append(rt)
    rig['clips'].append(rig_clip)
    (OUT/'image.rig.json').write_text(json.dumps(rig, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    spine = copy.deepcopy(a.SPINE)
    spine['animations']['walk_forward'] = clip
    (OUT/'image.json').write_text(json.dumps(spine, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    for filename in ('image.png', 'image.atlas'):
        shutil.copy2(a.SOURCE/filename, OUT/filename)
    data = {'bones': a.BONES, 'mesh': a.RIG['mesh'], 'image': a.RIG['image'], 'preview': clip, 'original': a.SPINE['animations']['walk']}
    template = (a.BASE/'viewer_template.html').read_text(encoding='utf-8')
    template = template.replace('冒险家 · 走路动画', '冒险家 · 向前走路')
    template = template.replace('循环预览', '向前走近').replace('让角色动起来', '朝画面前方走近')
    template = template.replace('交替抬脚，轻微摆动重心。可以暂停查看关节，也可以对比原来的动作。', '角色随迈步向前推进，逐渐走近镜头。可以暂停、调速和查看骨骼。')
    template = template.replace('<option value="walk_preview">小步走路 · 调整后</option><option value="original">原包 walk · 对比</option><option value="rest">静止 · 初始姿势</option>', '<option value="walk_preview">向前走路 · 六步</option>')
    template = template.replace('小步走路', '向前走路')
    template = template.replace('这一版保留原来的骨骼和权重，修正膝盖弯曲方向，并使用较小的迈步幅度。', '角色的位置持续向前移动，走到终点后停下。点击播放可从起点重播。')
    template = template.replace('单张正面图片适合这种轻量的原地走路。更大的跨步和前后遮挡，需要将腿部与衣摆分成独立图层。', '朝画面下方走近镜头，共六步；地面固定，角色的位置和大小随行进变化。')
    template = template.replace('width="480" height="720"', 'width="640" height="880"')
    template = template.replace('<div class="shadow"></div>', '<canvas id="floor" width="640" height="880"></canvas>')
    template = template.replace('width:360px;height:540px', 'width:360px;height:495px')
    template = template.replace('width:340px;height:510px', 'width:340px;height:467.5px')
    template = template.replace('</style>', '#floor{z-index:0}#skeleton{z-index:3}.stage{background:#202b3e}</style>')
    template = template.replace('position.x/240.0-1.0,1.0-position.y/360.0', 'position.x/320.0-1.0,1.0-position.y/440.0')
    template = template.replace('gl.viewport(0,0,480,720)', 'gl.viewport(0,0,640,880)')
    template = template.replace('let m=[c,s,-s,c,r.x+(d.x||0),r.y+(d.y||0)]', 'let m=[c*(d.scaleX??1),s*(d.scaleX??1),-s*(d.scaleY??1),c*(d.scaleY??1),r.x+(d.x||0),r.y+(d.y||0)]')
    template = template.replace("if(tracks.translate){d.x=value(tracks.translate,t,'x');d.y=-value(tracks.translate,t,'y');}", "if(tracks.translate){d.x=value(tracks.translate,t,'x');d.y=-value(tracks.translate,t,'y');}if(tracks.scale){d.scaleX=value(tracks.scale,t,'x');d.scaleY=value(tracks.scale,t,'y');}")
    template = template.replace('x+76.5', 'x+160').replace('y+40', 'y-50.56')
    template = template.replace('m[4]+76.5,y=m[5]+40', 'm[4]+160,y=m[5]-50.56')
    template = template.replace('clearRect(0,0,480,720)', 'clearRect(0,0,640,880)')
    template = template.replace("function duration(){return ui.clip.value==='original'?.8:1.2;}", 'function duration(){return 3.6;}')
    template = template.replace('max="1.2"', 'max="3.6"').replace('0.00 / 1.20 s', '0.00 / 3.60 s')
    template = template.replace('time=(time+(ms-previous)/1000*Number(ui.speed.value))%duration();draw(time);', "time=Math.min(duration(),time+(ms-previous)/1000*Number(ui.speed.value));if(time>=duration()){playing=false;ui.play.textContent='重播';}draw(time);")
    template = template.replace("ui.play.onclick=()=>{playing=!playing;", "ui.play.onclick=()=>{if(time>=duration()){time=0;playing=false;}playing=!playing;")
    floor_script = '''const fc=document.getElementById('floor').getContext('2d');fc.clearRect(0,0,640,880);fc.fillStyle='#202b3e';fc.fillRect(0,0,640,880);fc.fillStyle='#222f42';fc.fillRect(0,280,640,600);fc.strokeStyle='#34465c';fc.lineWidth=1;fc.beginPath();for(let x=-1280;x<=1920;x+=320){fc.moveTo(320,280);fc.lineTo(x,880);}for(const y of[340,388,444,506,576,654,740,834]){fc.moveTo(0,y);fc.lineTo(640,y);}fc.stroke();const rm=transforms[0],rs=Math.hypot(rm[0],rm[1]),ground=rm[5]-50.56+203.44*rs;fc.fillStyle='#162133';fc.beginPath();fc.ellipse(320,ground+8*rs,113*rs,11.5*rs,0,0,Math.PI*2);fc.fill();'''
    template = template.replace('window.lastPose={transforms,positions:Array.from(positions)};', floor_script+'window.lastPose={transforms,positions:Array.from(positions)};')
    template = template.replace('__RIG_DATA__', json.dumps(data, ensure_ascii=False, separators=(',', ':')).replace('</', '<\\/'))
    (OUT/'walk_forward.html').write_text(template, encoding='utf-8')
    return clip


def export_godot():
    text = (a.SOURCE/'image.tscn').read_text(encoding='utf-8').replace('load_steps=6', 'load_steps=7', 1)
    paths = {}
    for bone in a.BONES:
        paths[bone['id']] = (paths[bone['parentId']] if bone['parentId'] else 'Skeleton2D') + '/' + bone['name']
    lines = ['[sub_resource type="Animation" id="Animation_walk_forward"]', 'resource_name = "walk_forward"', 'length = 3.6', 'step = 0.02']
    ti = 0
    for name in POSES[0]:
        bone = a.BONES[a.NAMES[name]]
        for prop in ('rotation', 'position', 'scale'):
            if prop == 'rotation' and 'rotation' not in POSES[0][name]:
                continue
            if prop == 'position' and 'y' not in POSES[0][name]:
                continue
            if prop == 'scale' and 'scaleX' not in POSES[0][name]:
                continue
            values = []
            for p in POSES:
                d = p[name]
                if prop == 'rotation':
                    values.append(f"{math.radians(bone['rest']['rotation']+d['rotation']):.9f}")
                elif prop == 'position':
                    values.append(f"Vector2({bone['rest']['x']-163.5+d['x']:.6f}, {bone['rest']['y']-317.5+d['y']:.6f})")
                else:
                    values.append(f"Vector2({d['scaleX']:.6f}, {d['scaleY']:.6f})")
            prefix = f'tracks/{ti}'
            lines += [f'{prefix}/type = "value"', f'{prefix}/enabled = true', f'{prefix}/path = NodePath("{paths[bone["id"]]}:{prop}")', f'{prefix}/interp = 1', f'{prefix}/loop_wrap = false', f'{prefix}/keys = {{', '"times": PackedFloat32Array('+', '.join(map(str, TIMES))+'),', '"transitions": PackedFloat32Array('+', '.join('1' for _ in TIMES)+'),', '"update": 0,', '"values": ['+', '.join(values)+']', '}']
            ti += 1
    text = text.replace('[sub_resource type="AnimationLibrary"', '\n'.join(lines)+'\n\n[sub_resource type="AnimationLibrary"', 1)
    text = text.replace('"walk": SubResource("Animation_walk")', '"walk": SubResource("Animation_walk"), "walk_forward": SubResource("Animation_walk_forward")', 1)
    text = text.replace('[node name="AnimationPlayer" type="AnimationPlayer" parent="."]', '[node name="AnimationPlayer" type="AnimationPlayer" parent="."]\nautoplay = "walk_forward"', 1)
    (OUT/'image.tscn').write_text(text, encoding='utf-8')
    project = OUT/'godot_project'
    assets = project/'auto_rig'
    assets.mkdir(parents=True, exist_ok=True)
    for file in ('image.png', 'image.tscn'):
        shutil.copy2(OUT/file, assets/file)
    source_project = (a.OUT/'godot_project/project.godot').read_text(encoding='utf-8')
    source_project = source_project.replace('冒险家走路预览', '冒险家向前走路').replace('viewport_width=480', 'viewport_width=640').replace('viewport_height=720', 'viewport_height=880')
    (project/'project.godot').write_text(source_project, encoding='utf-8')
    (project/'main.tscn').write_text('''[gd_scene load_steps=2 format=3]
[ext_resource type="PackedScene" path="res://auto_rig/image.tscn" id="1"]
[node name="ForwardWalk" type="Node2D"]
[node name="Character" parent="." instance=ExtResource("1")]
position = Vector2(323.5, 266.94)
''', encoding='utf-8')


def export_media():
    images, alpha_frames = [], []
    bone_images = []
    contact = Image.new('RGB', (320*4, 440), '#202b3e')
    for i in range(73):
        t = i/20
        alpha, image, matrices = render(t)
        image.save(TEMP/f'frame_{i:03d}.png')
        images.append(image)
        alpha_frames.append(alpha)
        if i in (0, 24, 48, 72):
            contact.paste(image.resize((320, 440), Image.Resampling.LANCZOS), ((i//24)*320, 0))
        if i%2 == 0:
            bone_images.append(skeleton(image.copy(), matrices))
        if i%24 == 0:
            print(f'Rendered {i}/72', flush=True)
    contact.save(OUT/'walk_forward_contact.png')
    durations = [50]*73
    durations[-1] = 600
    # Build a fixed palette from several distances to keep the colors stable.
    palette_source = Image.new('RGB', (640*4, 880))
    for i, frame in enumerate((images[0], images[24], images[48], images[72])):
        palette_source.paste(frame, (i*640, 0))
    palette = palette_source.quantize(colors=255, method=Image.Quantize.MEDIANCUT)
    palette_images = [im.quantize(palette=palette, dither=Image.Dither.NONE) for im in images]
    palette_images[0].save(OUT/'walk_forward.gif', save_all=True, append_images=palette_images[1:], duration=durations, loop=0, disposal=2, optimize=False)
    alpha_frames[0].save(OUT/'walk_forward_transparent.webp', save_all=True, append_images=alpha_frames[1:], duration=durations, loop=0, lossless=False, quality=92, method=3)
    bone_images[0].save(OUT/'walk_forward_bones.gif', save_all=True, append_images=bone_images[1:], duration=[100]*(len(bone_images)-1)+[600], loop=0, disposal=2)
    for i in range(73, 84):
        shutil.copy2(TEMP/'frame_072.png', TEMP/f'frame_{i:03d}.png')
    subprocess.run(['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y', '-framerate', '20', '-i', str(TEMP/'frame_%03d.png'), '-frames:v', '84', '-c:v', 'libx264', '-crf', '18', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', str(OUT/'walk_forward.mp4')], check=True)


def verify(clip):
    cross = lambda x, y: x[:, 0]*y[:, 1]-x[:, 1]*y[:, 0]
    ref = cross(a.VERTS[a.TRIS[:, 1], :2]-a.VERTS[a.TRIS[:, 0], :2], a.VERTS[a.TRIS[:, 2], :2]-a.VERTS[a.TRIS[:, 0], :2])
    flipped = 0
    reference = {}
    for t in np.linspace(0, DURATION, 241):
        verts = a.deform(world(pose(float(t))))
        areas = cross(verts[a.TRIS[:, 1]]-verts[a.TRIS[:, 0]], verts[a.TRIS[:, 2]]-verts[a.TRIS[:, 0]])
        flipped = max(flipped, int(np.sum(ref*areas < -1e-8)))
    for t in (0, 1.2, 2.4, 3.6):
        reference[str(t)] = (a.deform(world(pose(t)))+OFFSET).reshape(-1).tolist()
    (a.BASE/'forward_reference.json').write_text(json.dumps(reference), encoding='utf-8')
    y = [pose(float(t))['root']['y'] for t in np.linspace(0, DURATION, 361)]
    report = {'duration_seconds': DURATION, 'step_count': 6, 'root_forward_distance_px': 210, 'initial_scale': .65, 'final_scale': .95, 'sampled_poses': 241, 'max_flipped_triangles': flipped, 'root_motion_included': True, 'animation_loop': False}
    assert flipped == 0
    assert abs(y[-1]-y[0]-210)<1e-6
    (OUT/'motion_check.json').write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding='utf-8')
    print(json.dumps(report), flush=True)


def package():
    (OUT/'使用说明.txt').write_text('''向前走路版：角色朝画面前方（下方）走近镜头，3.6 秒走六步，随后停下。
角色的根骨实际移动 210 像素；显示大小从 65% 增加到 95%，用于表现走近。固定地面用于观察移动距离。

walk_forward.gif / walk_forward.mp4：直接观看；包含终点短暂停留。
walk_forward.html：可暂停、调速、显示骨骼与网格；走到终点后点击重播。
walk_forward_transparent.webp：保留透明背景的向前移动动画。
walk_forward_bones.gif：同一动作叠加骨骼。
image.json + image.atlas + image.png：新增 walk_forward 的 Spine 风格动画，含根骨位移和缩放。未在官方 Spine 编辑器验证导入。
image.tscn / godot_project：新增并自动播放 walk_forward 的 Godot 4 场景，包含根骨位移与缩放；工程入口为 godot_project/project.godot。场景已做静态检查，未在 Godot 引擎中运行验证。
image.rig.json：在原工具中选择 walk_forward，可播放包含根骨向前位移的骨骼动作。原工具格式不包含缩放轨道，因此走近镜头的大小变化以网页、GIF、Spine 风格文件或 Godot 场景为准。

原图、原始压缩包和上一版预览均保留。新动作沿用经过修正的腿部弯曲方向，并按步频推进位置。检查 241 个姿势，没有三角形翻转。
''', encoding='utf-8')
    archive = a.BASE/'冒险家-向前走路.zip'
    with zipfile.ZipFile(archive, 'w', compression=zipfile.ZIP_DEFLATED) as z:
        for f in sorted(OUT.rglob('*')):
            if f.is_file():
                z.write(f, Path('冒险家-向前走路')/f.relative_to(OUT))
    print('Forward walk package ready', flush=True)


if __name__ == '__main__':
    clip = export_data()
    export_godot()
    verify(clip)
    export_media()
    package()
