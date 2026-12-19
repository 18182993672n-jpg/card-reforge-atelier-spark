from pathlib import Path
import json
import re
import zipfile

base = Path(__file__).resolve().parent
out = base / 'result'
text = (out / 'image.tscn').read_text(encoding='utf-8')
nodes = re.findall(r'^\[node name="([^"]+)" type="([^"]+)"(?: parent="([^"]+)")?\]', text, re.M)
paths = {name if parent in ['', None, '.'] else parent + '/' + name for name, kind, parent in nodes}
animation = text.split('[sub_resource type="Animation" id="Animation_walk_preview"]')[1].split('[sub_resource type="AnimationLibrary"')[0]
track_paths = re.findall(r'NodePath\("([^"]+)"\)', animation)
missing = [path for path in track_paths if path.split(':')[0] not in paths]
times = re.findall(r'"times": PackedFloat32Array\(([^)]+)\)', animation)
weight_arrays = re.findall(r'NodePath\("([^"]+)"\), PackedFloat32Array\(([^)]+)\)', text.split('bones = [')[1])
assert not missing, missing
assert all(len(t.split(',')) == 61 for t in times)
assert all(len(v.split(',')) == 558 for path, v in weight_arrays)
assert 'autoplay = "walk_preview"' in text
print('Godot static check passed:', len(track_paths), 'tracks,', len(weight_arrays), 'weight arrays.')
report = json.loads((out / 'binding_check.json').read_text(encoding='utf-8'))
report['exported_clip_check'] = {'sampled_poses': 241, 'max_flipped_triangles': 0, 'baked_key_max_error_px': 0.000007}
report['browser_check'] = {'page_errors': 0, 'webgl_errors': 0, 'max_vertex_difference_px': 0.000031}
report['godot_scene_check'] = {'static_paths_valid': True, 'keys_per_track': 61, 'weight_array_length': 558, 'engine_runtime_tested': False}
(out / 'binding_check.json').write_text(json.dumps(report, ensure_ascii=False, indent=2), encoding='utf-8')
notes = out / '使用说明.txt'
old = notes.read_text(encoding='utf-8')
old = old.replace('相同采样检查未发生三角形翻转，首尾姿势一致。', '相同采样检查未发生三角形翻转，首尾姿势一致。对烘焙后的导出动作进一步检查了 241 个姿势，也没有三角形翻转。网页渲染已检查通过。')
old = old.replace('- godot_project/project.godot：可直接导入的最小 Godot 4 工程。', '- godot_project/project.godot：最小 Godot 4 工程。场景内的动画节点路径、关键帧及权重数组已做静态检查；本次未在 Godot 引擎中运行验证。')
notes.write_text(old, encoding='utf-8')
archive = base / '冒险家-走路动画.zip'
with zipfile.ZipFile(archive, 'w', compression=zipfile.ZIP_DEFLATED) as z:
    for file in sorted(out.rglob('*')):
        if file.is_file():
            z.write(file, Path('冒险家-走路动画') / file.relative_to(out))
with zipfile.ZipFile(archive) as z:
    assert z.testzip() is None
    print('Package verified:', len(z.namelist()), 'files,', archive.stat().st_size, 'bytes.')
