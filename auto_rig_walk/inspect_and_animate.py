from pathlib import Path
import json
import math
import copy
import zipfile
import subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFont

BASE = Path(__file__).resolve().parent
SOURCE = BASE / 'auto_rig'
OUT = BASE / 'result'
OUT.mkdir(exist_ok=True)
RIG = json.loads((SOURCE / 'image.rig.json').read_text(encoding='utf-8'))
SPINE = json.loads((SOURCE / 'image.json').read_text(encoding='utf-8'))
BONES = RIG['bones']
IDS = {b['id']: i for i, b in enumerate(BONES)}
NAMES = {b['name']: i for i, b in enumerate(BONES)}
VERTS = np.array([[v['x'], v['y'], 1.] for v in RIG['mesh']['verts']])
TRIS = np.array(RIG['mesh']['tris']).reshape(-1, 3)
UV = np.array([[v['u'] * RIG['width'], v['v'] * RIG['height']] for v in RIG['mesh']['verts']])
WEIGHTS = np.zeros((len(VERTS), len(BONES)))
for vi, v in enumerate(RIG['mesh']['verts']):
    for w in v['binds']:
        WEIGHTS[vi, IDS[w['boneId']]] += w['weight']


def matrix(x, y, degrees):
    a = math.radians(degrees)
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, x], [s, c, y], [0., 0., 1.]])


def world(delta=None):
    delta = delta or {}
    result = []
    for bone in BONES:
        r = bone['rest']
        d = delta.get(bone['name'], {})
        m = matrix(r['x'] + d.get('x', 0), r['y'] + d.get('y', 0), r['rotation'] + d.get('rotation', 0))
        if bone['parentId']:
            m = result[IDS[bone['parentId']]] @ m
        result.append(m)
    return np.array(result)


REST = world()
INV = np.linalg.inv(REST)


def deform(transforms):
    moved = np.einsum('bij,vj->bvi', transforms @ INV, VERTS)
    return np.einsum('vb,bvi->vi', WEIGHTS, moved)[:, :2]


def sample(keys, t, key, spine=False):
    if not keys:
        return 0.
    if t <= keys[0].get('time', 0):
        return keys[0].get(key, 0.)
    for a, b in zip(keys, keys[1:]):
        if t <= b.get('time', 0):
            q = (t - a.get('time', 0)) / (b.get('time', 0) - a.get('time', 0))
            if 'curve' in a or a.get('ease', '').startswith('ease'):
                q = q * q * (3 - 2 * q)
            return a.get(key, 0) * (1 - q) + b.get(key, 0) * q
    return keys[-1].get(key, 0.)


def original(t):
    delta = {}
    for name, tracks in SPINE['animations']['walk']['bones'].items():
        delta[name] = {'rotation': -sample(tracks.get('rotate', []), t, 'angle')}
        if 'translate' in tracks:
            delta[name]['x'] = sample(tracks['translate'], t, 'x')
            delta[name]['y'] = -sample(tracks['translate'], t, 'y')
    return delta


def gait(t):
    # A modest frontal step, with the original skin and its existing binding.
    phase = 2 * math.pi * t / 1.2
    sway = 2.3 * math.sin(phase)
    bob = -2.2 * (1 - math.cos(2 * phase)) / 2
    delta = {'root': {'x': sway, 'y': bob}}
    delta['spine'] = {'rotation': 0.8 * math.sin(phase)}
    delta['chest'] = {'rotation': -0.65 * math.sin(phase)}
    delta['head'] = {'rotation': -0.15 * math.sin(phase)}
    for side, offset, bend in [('l', 0, 1), ('r', math.pi, -1)]:
        p = phase + offset
        lift = 18 * max(0, math.sin(p)) ** 2
        # The stance foot stays at its original sole; swing foot lifts and moves slightly inward.
        foot = REST[NAMES['foot_' + side], :2, 2].copy()
        foot[0] += bend * 7 * math.sin(p)
        foot[1] -= lift
        hip = REST[NAMES['thigh_' + side], :2, 2] + np.array([sway, bob])
        v = foot - hip
        l1 = BONES[NAMES['thigh_' + side]]['length']
        l2 = BONES[NAMES['shin_' + side]]['length']
        distance = np.linalg.norm(v)
        # Keep the same knee branch as the source rest pose.
        elbow = bend * math.acos(np.clip((distance * distance - l1 * l1 - l2 * l2) / (2 * l1 * l2), -1, 1))
        a = math.atan2(v[1], v[0]) - math.atan2(l2 * math.sin(elbow), l1 + l2 * math.cos(elbow))
        thigh = BONES[NAMES['thigh_' + side]]['rest']['rotation']
        shin = BONES[NAMES['shin_' + side]]['rest']['rotation']
        delta['thigh_' + side] = {'rotation': math.degrees(a) - thigh}
        delta['shin_' + side] = {'rotation': math.degrees(elbow) - shin}
        # Counterrotate the foot bone to keep the sole direction stable.
        delta['foot_' + side] = {'rotation': -(delta['thigh_' + side]['rotation'] + delta['shin_' + side]['rotation'])}
        delta['arm_' + side] = {'rotation': -bend * 2.2 * math.sin(p)}
        delta['forearm_' + side] = {'rotation': bend * .8 * math.sin(p + .35)}
        delta['hand_' + side] = {'rotation': -bend * .32 * math.sin(p + .55)}
    for name in ['hair4', 'hair4_2', 'hair3', 'hair3_2']:
        delta[name] = {'rotation': .35 * math.sin(phase - .3)}
    return delta


TEXTURE = np.array(Image.open(SOURCE / 'image.png').convert('RGBA')).astype(np.float32) / 255
TEXTURE[:, :, :3] *= TEXTURE[:, :, 3:4]
H, W = TEXTURE.shape[:2]


def raster(positions, size=(480, 720), scale=1., offset=None):
    width, height = size
    shift = np.array(offset if offset is not None else [(width - RIG['width'] * scale) / 2, 40])
    dest = positions * scale + shift
    canvas = np.zeros((height, width, 4), dtype=np.float32)
    for idx in TRIS:
        q = dest[idx]
        determinant = (q[1, 0] - q[0, 0]) * (q[2, 1] - q[0, 1]) - (q[1, 1] - q[0, 1]) * (q[2, 0] - q[0, 0])
        if abs(determinant) < 1e-7:
            continue
        xmin = max(0, int(np.floor(q[:, 0].min())))
        xmax = min(width - 1, int(np.ceil(q[:, 0].max())))
        ymin = max(0, int(np.floor(q[:, 1].min())))
        ymax = min(height - 1, int(np.ceil(q[:, 1].max())))
        if xmax < xmin or ymax < ymin:
            continue
        yy, xx = np.mgrid[ymin:ymax+1, xmin:xmax+1]
        dx, dy = xx + .5 - q[0, 0], yy + .5 - q[0, 1]
        a = (dx * (q[2, 1] - q[0, 1]) - dy * (q[2, 0] - q[0, 0])) / determinant
        b = ((q[1, 0] - q[0, 0]) * dy - (q[1, 1] - q[0, 1]) * dx) / determinant
        inside = (a >= -1e-6) & (b >= -1e-6) & (a + b <= 1.000001)
        if not inside.any():
            continue
        uv = UV[idx]
        sx = uv[0, 0] + a[inside] * (uv[1, 0] - uv[0, 0]) + b[inside] * (uv[2, 0] - uv[0, 0]) - .5
        sy = uv[0, 1] + a[inside] * (uv[1, 1] - uv[0, 1]) + b[inside] * (uv[2, 1] - uv[0, 1]) - .5
        sx, sy = np.clip(sx, 0, W-1), np.clip(sy, 0, H-1)
        x0, y0 = np.floor(sx).astype(int), np.floor(sy).astype(int)
        x1, y1 = np.minimum(x0 + 1, W-1), np.minimum(y0 + 1, H-1)
        fx, fy = (sx - x0)[:, None], (sy - y0)[:, None]
        tex = (TEXTURE[y0, x0] * (1-fx) + TEXTURE[y0, x1] * fx) * (1-fy) + (TEXTURE[y1, x0] * (1-fx) + TEXTURE[y1, x1] * fx) * fy
        ys, xs = yy[inside], xx[inside]
        canvas[ys, xs] = tex + canvas[ys, xs] * (1 - tex[:, 3:4])
    alpha = canvas[:, :, 3:4]
    canvas[:, :, :3] = np.divide(canvas[:, :, :3], alpha, out=np.zeros_like(canvas[:, :, :3]), where=alpha > 1e-6)
    return Image.fromarray(np.clip(canvas * 255 + .5, 0, 255).astype(np.uint8)), dest


def skeleton(image, transforms, labels=False):
    draw = ImageDraw.Draw(image)
    shift = np.array([(image.width - RIG['width']) / 2, 40])
    for i, bone in enumerate(BONES):
        start = transforms[i, :2, 2] + shift
        end = (transforms[i] @ np.array([bone['length'], 0, 1]))[:2] + shift
        draw.line([tuple(start), tuple(end)], fill=bone['color'], width=2)
        draw.ellipse((start[0]-3, start[1]-3, start[0]+3, start[1]+3), fill=bone['color'])
        if labels and not bone['name'].startswith('hair'):
            draw.text(tuple(start + [4, -12]), bone['name'], fill='white', font=ImageFont.truetype('C:/Windows/Fonts/arial.ttf', 11), stroke_width=1, stroke_fill='#132036')
    return image


def backdrop(image):
    bg = Image.new('RGBA', image.size, '#202b3e')
    d = ImageDraw.Draw(bg)
    d.ellipse((114, 660, 366, 696), fill='#141d2c')
    return Image.alpha_composite(bg, image).convert('RGB')


def contact(mode, filename):
    sheet = Image.new('RGB', (8 * 240, 384), '#202b3e')
    duration = .8 if mode == 'original' else 1.2
    for i in range(8):
        t = i * duration / 8
        transforms = world(original(t) if mode == 'original' else gait(t))
        image, _ = raster(deform(transforms))
        image = backdrop(image).resize((240, 360), Image.Resampling.LANCZOS)
        sheet.paste(image, (i * 240, 24))
        ImageDraw.Draw(sheet).text((i*240+12, 7), f'{t:.2f}s', fill='white')
    sheet.save(OUT / filename)


def audit():
    error = float(np.max(np.abs(deform(REST) - VERTS[:, :2])))
    report = {'bone_count': len(BONES), 'vertex_count': len(VERTS), 'triangle_count': len(TRIS),
              'missing_bone_references': [], 'max_weight_sum_error': float(np.max(np.abs(WEIGHTS.sum(axis=1)-1))),
              'bind_pose_max_error_px': error, 'original_clips': list(SPINE['animations']),
              'observations': ['All original vertices have normalized skin weights and valid bone references.',
                               'The original preview GIF shows idle rather than walk.',
                               'The original knee/foot IK changes to the opposite knee bend branch.',
                               'The sprite uses a single mesh; the garment and legs are not independent layers.',
                               'The foot pivots are placed near the sole rather than the ankle.']}
    for label, fn, duration in [('original_walk', original, .8), ('walk_preview', gait, 1.2)]:
        frames = [deform(world(fn(i * duration/48))) for i in range(49)]
        cross = lambda a, b: a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]
        reference = cross(VERTS[TRIS[:, 1], :2] - VERTS[TRIS[:, 0], :2], VERTS[TRIS[:, 2], :2] - VERTS[TRIS[:, 0], :2])
        flipped = []
        for frame in frames:
            ar = cross(frame[TRIS[:, 1]] - frame[TRIS[:, 0]], frame[TRIS[:, 2]] - frame[TRIS[:, 0]])
            flipped.append(int(np.sum(ar * reference < -1e-8)))
        report[label] = {'max_flipped_triangles': max(flipped), 'loop_vertex_max_error_px': float(np.max(np.abs(frames[-1]-frames[0])))}
    (OUT / 'binding_check.json').write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding='utf-8')
    print(json.dumps(report, indent=2), flush=True)
    image, _ = raster(deform(REST))
    skeleton(backdrop(image).convert('RGBA'), REST, True).save(OUT / 'binding_skeleton.png')


if __name__ == '__main__':
    audit()
    contact('original', 'original_walk_contact.png')
    contact('preview', 'walk_contact.png')
    print('Inspection frames ready', flush=True)
