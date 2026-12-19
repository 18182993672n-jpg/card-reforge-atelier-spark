from pathlib import Path
import copy
import json
import math
import shutil
import subprocess
import zipfile
import numpy as np
from PIL import Image, ImageDraw
import inspect_and_animate as a

OUT, SOURCE = a.OUT, a.SOURCE
TIMES = [round(i / 50, 6) for i in range(61)]
POSES = [a.gait(t) for t in TIMES]
NAMES = list(POSES[0])


def export_animation():
    rig = copy.deepcopy(a.RIG)
    for bone in rig['bones']:
        bone['pose'] = copy.deepcopy(bone['rest'])
    clip = {'id': 'walk_preview', 'duration': 1.2, 'loop': True, 'footIk': False, 'ease': 'linear', 'tracks': []}
    spine_clip = {'bones': {}}
    for name in NAMES:
        track = {'boneId': a.BONES[a.NAMES[name]]['id']}
        spine_track = {}
        if 'rotation' in POSES[0][name]:
            track['rotate'] = [{'time': t, 'rotation': round(p[name]['rotation'], 6), 'ease': 'linear'} for t, p in zip(TIMES, POSES)]
            spine_track['rotate'] = [{'time': t, 'angle': round(-p[name]['rotation'], 6)} for t, p in zip(TIMES, POSES)]
        if 'x' in POSES[0][name] or 'y' in POSES[0][name]:
            track['translate'] = [{'time': t, 'x': round(p[name].get('x', 0), 6), 'y': round(p[name].get('y', 0), 6), 'ease': 'linear'} for t, p in zip(TIMES, POSES)]
            spine_track['translate'] = [{'time': t, 'x': round(p[name].get('x', 0), 6), 'y': round(-p[name].get('y', 0), 6)} for t, p in zip(TIMES, POSES)]
        clip['tracks'].append(track)
        spine_clip['bones'][name] = spine_track
    rig['clips'].append(clip)
    (OUT / 'image.rig.json').write_text(json.dumps(rig, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    spine = copy.deepcopy(a.SPINE)
    spine['animations']['walk_preview'] = spine_clip
    (OUT / 'image.json').write_text(json.dumps(spine, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    shutil.copy2(SOURCE / 'image.png', OUT / 'image.png')
    shutil.copy2(SOURCE / 'image.atlas', OUT / 'image.atlas')
    data = {'bones': a.BONES, 'mesh': a.RIG['mesh'], 'image': a.RIG['image'], 'preview': spine_clip, 'original': a.SPINE['animations']['walk']}
    html = (a.BASE / 'viewer_template.html').read_text(encoding='utf-8').replace('__RIG_DATA__', json.dumps(data, ensure_ascii=False, separators=(',', ':')).replace('</', '<\\/'))
    (OUT / 'walk_preview.html').write_text(html, encoding='utf-8')
    return spine_clip


def export_godot():
    # Bake absolute local transforms; do not apply another runtime IK pass.
    text = (SOURCE / 'image.tscn').read_text(encoding='utf-8').replace('load_steps=6', 'load_steps=7', 1)
    lines = ['[sub_resource type="Animation" id="Animation_walk_preview"]', 'resource_name = "walk_preview"', 'length = 1.2', 'loop_mode = 1', 'step = 0.02']
    ti = 0
    paths = {}
    for bone in a.BONES:
        parent = paths[bone['parentId']] if bone['parentId'] else 'Skeleton2D'
        paths[bone['id']] = parent + '/' + bone['name']
    for name in NAMES:
        bone = a.BONES[a.NAMES[name]]
        for property in ('rotation', 'position'):
            if property == 'rotation' and 'rotation' not in POSES[0][name]:
                continue
            if property == 'position' and not ('x' in POSES[0][name] or 'y' in POSES[0][name]):
                continue
            values = []
            for p in POSES:
                d = p[name]
                if property == 'rotation':
                    values.append(f"{math.radians(bone['rest']['rotation'] + d['rotation']):.9f}")
                else:
                    # Godot scene is centered, while the original rig is in image coordinates.
                    values.append(f"Vector2({bone['rest']['x'] - a.RIG['width']/2 + d.get('x', 0):.6f}, {bone['rest']['y'] - a.RIG['height']/2 + d.get('y', 0):.6f})")
            prefix = f'tracks/{ti}'
            lines += [f'{prefix}/type = "value"', f'{prefix}/imported = false', f'{prefix}/enabled = true',
                      f'{prefix}/path = NodePath("{paths[bone["id"]]}:{property}")', f'{prefix}/interp = 1', f'{prefix}/loop_wrap = true',
                      f'{prefix}/keys = {{', '"times": PackedFloat32Array(' + ', '.join(map(str, TIMES)) + '),',
                      '"transitions": PackedFloat32Array(' + ', '.join('1' for _ in TIMES) + '),', '"update": 0,',
                      '"values": [' + ', '.join(values) + ']', '}']
            ti += 1
    text = text.replace('[sub_resource type="AnimationLibrary"', '\n'.join(lines) + '\n\n[sub_resource type="AnimationLibrary"', 1)
    text = text.replace('"walk": SubResource("Animation_walk")', '"walk": SubResource("Animation_walk"), "walk_preview": SubResource("Animation_walk_preview")', 1)
    text = text.replace('[node name="AnimationPlayer" type="AnimationPlayer" parent="."]', '[node name="AnimationPlayer" type="AnimationPlayer" parent="."]\nautoplay = "walk_preview"', 1)
    (OUT / 'image.tscn').write_text(text, encoding='utf-8')
    project = OUT / 'godot_project'
    assets = project / 'auto_rig'
    assets.mkdir(parents=True, exist_ok=True)
    for file in ('image.png', 'image.tscn'):
        shutil.copy2(OUT / file, assets / file)
    (project / 'project.godot').write_text('''config_version=5

[application]
config/name="冒险家走路预览"
run/main_scene="res://main.tscn"

[display]
window/size/viewport_width=480
window/size/viewport_height=720
window/stretch/mode="canvas_items"

[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
environment/defaults/default_clear_color=Color(0.1255, 0.1686, 0.2431, 1)
''', encoding='utf-8')
    (project / 'main.tscn').write_text('''[gd_scene load_steps=2 format=3]

[ext_resource type="PackedScene" path="res://auto_rig/image.tscn" id="1"]

[node name="WalkPreview" type="Node2D"]

[node name="Character" parent="." instance=ExtResource("1")]
position = Vector2(240, 357.5)
''', encoding='utf-8')


def export_media():
    transparent_dir = OUT / 'transparent_frames'
    video_dir = a.BASE / 'video_frames'
    transparent_dir.mkdir(exist_ok=True)
    video_dir.mkdir(exist_ok=True)
    clean, bone_frames, palette_frames = [], [], []
    sprite = Image.new('RGBA', (480*6, 720*5))
    for i in range(30):
        transforms = a.world(a.gait(i/25))
        frame, _ = a.raster(a.deform(transforms))
        frame.save(transparent_dir / f'walk_{i:02d}.png')
        sprite.paste(frame, (i%6*480, i//6*720))
        clean.append(frame)
        bg = a.backdrop(frame)
        bg.save(video_dir / f'frame_{i:03d}.png')
        palette_frames.append(bg)
        bone_frames.append(a.skeleton(bg.convert('RGBA'), transforms).convert('RGB'))
        if i % 10 == 0:
            print(f'Rendered {i+1}/30', flush=True)
    clean[0].save(OUT / 'walk_transparent.webp', save_all=True, append_images=clean[1:], duration=40, loop=0, lossless=True, method=6)
    sprite.save(OUT / 'walk_spritesheet.png')
    # A shared palette avoids color flicker across frames.
    palette = palette_frames[0].quantize(colors=240, method=Image.Quantize.MEDIANCUT)
    for i, image in enumerate(palette_frames):
        palette_frames[i] = image.quantize(palette=palette, dither=Image.Dither.NONE)
    palette_frames[0].save(OUT / 'walk.gif', save_all=True, append_images=palette_frames[1:], duration=40, loop=0, disposal=2, optimize=False)
    bone_frames[0].save(OUT / 'walk_bones.gif', save_all=True, append_images=bone_frames[1:], duration=40, loop=0, disposal=2)
    command = ['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y', '-stream_loop', '5', '-framerate', '25', '-i', str(video_dir/'frame_%03d.png'), '-frames:v', '180', '-c:v', 'libx264', '-crf', '18', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', str(OUT/'walk.mp4')]
    subprocess.run(command, check=True)
    metadata = {'frame_width': 480, 'frame_height': 720, 'columns': 6, 'rows': 5, 'frame_count': 30, 'fps': 25, 'duration_seconds': 1.2, 'loop': True, 'frame_names': [f'walk_{i:02d}.png' for i in range(30)], 'origin': {'x': 236.5, 'y': 470.56}, 'image_offset': {'x': 76.5, 'y': 40}}
    (OUT / 'walk_spritesheet.json').write_text(json.dumps(metadata, ensure_ascii=False, indent=2), encoding='utf-8')


def readme_and_zip():
    (OUT / '使用说明.txt').write_text('''绑定检查结论：基本成功，可以由骨骼带动原图，但原包的 walk 动作需要调整。

检查了 24 根骨骼、558 个顶点、791 个三角形。所有骨骼引用有效，顶点权重之和约为 1，初始姿势复原误差小于 0.000001 像素。
原包 GIF 是待机；实际播放原包 walk 时，膝盖 IK 反向弯曲，裤腿和衣摆明显拉扯。检查 49 个采样姿势，最多 19 个三角形翻转。
新动作 walk_preview 保持原骨骼、原网格和原权重，修正膝盖方向，用 1.2 秒的小步走路循环。左右脚交替抬起、脚底方向稳定、重心轻微摆动。相同采样检查未发生三角形翻转，首尾姿势一致。

观看：
1. walk.gif：双击即可看走路循环。
2. walk_bones.gif：同一动作叠加骨骼，便于观察绑定。
3. walk_preview.html：用现代浏览器打开，可暂停、调速、显示骨骼/网格、对比原包 walk。无需联网。
4. walk.mp4：7.2 秒视频，包含 6 个循环。

使用素材：
- walk_transparent.webp：保留透明背景的动画。
- transparent_frames/：30 张透明 PNG，480×720，25 fps，1.2 秒。
- walk_spritesheet.png / .json：6 列 × 5 行的帧图及描述。
- image.rig.json：在 GameImageToolkit 中重新打开，选择 walk_preview；已烘焙动作，footIk=false。
- image.json + image.atlas + image.png：新增 walk_preview 的 Spine 风格导出，保留原有动作。未在官方 Spine 编辑器内验证导入。
- image.tscn：Godot 4 场景，新增并自动播放 walk_preview。与 image.png 一起放入项目 res://auto_rig/。
- godot_project/project.godot：可直接导入的最小 Godot 4 工程。

限制：本角色来自单张正面图，腿部与衣摆共用一个网格，脚骨轴心接近鞋底而非脚踝。因此这一版使用小步原地走路。要做明显的大步、侧身和前后遮挡，需要把腿、鞋和衣摆拆成独立图层，再调整脚踝轴心及局部权重。

原压缩包未修改。binding_check.json 为检查数据，original_walk_contact.png 与 walk_contact.png 为动作对比。
''', encoding='utf-8')
    archive = a.BASE / '冒险家-走路动画.zip'
    with zipfile.ZipFile(archive, 'w', compression=zipfile.ZIP_DEFLATED) as z:
        for file in sorted(OUT.rglob('*')):
            if file.is_file():
                z.write(file, Path('冒险家-走路动画') / file.relative_to(OUT))
    print(f'Export complete: {archive}', flush=True)


if __name__ == '__main__':
    a.audit()
    a.contact('preview', 'walk_contact.png')
    export_animation()
    export_godot()
    export_media()
    readme_and_zip()
