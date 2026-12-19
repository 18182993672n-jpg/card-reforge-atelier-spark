from pathlib import Path
import base64
import json
import math
import shutil
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

BASE = Path(__file__).resolve().parent
OUT = BASE / 'side_code'
OUT.mkdir(exist_ok=True)
PARTS = OUT / 'parts'
PARTS.mkdir(exist_ok=True)
SOURCE = Path(r'./local-inputs/input-9209402c.png')
shutil.copy2(SOURCE, OUT / 'source.png')
image = Image.open(SOURCE).convert('RGBA')
pixels = np.array(image)
solid = Image.fromarray((pixels[:, :, 3] > 8).astype('uint8')*255)
near = np.array(solid.filter(ImageFilter.MaxFilter(3))) > 0
pixels[:, :, 3] = np.where(near, pixels[:, :, 3], 0)
pixels[pixels[:, :, 3] == 0, :3] = 0
image = Image.fromarray(pixels)
W, H = image.size


def mask(points):
    im = Image.new('L', (W, H))
    ImageDraw.Draw(im).polygon(points, fill=255)
    return im


def extract(points):
    arr = np.array(image)
    arr[:, :, 3] = np.minimum(arr[:, :, 3], np.array(mask(points)))
    arr[arr[:, :, 3] == 0, :3] = 0
    return Image.fromarray(arr)


NEAR_THIGH = [(164, 477), (192, 473), (223, 474), (230, 494), (233, 534), (222, 555), (193, 557), (173, 545), (159, 521), (156, 490)]
NEAR_SHIN = [(180, 539), (224, 537), (228, 566), (224, 588), (176, 590), (174, 557)]
FAR_SHIN = [(111, 535), (162, 536), (167, 550), (158, 585), (152, 595), (104, 592), (103, 568)]
NEAR_BOOT = [(183, 576), (220, 574), (228, 588), (232, 630), (224, 640), (162, 640), (150, 630), (157, 612), (174, 598)]
FAR_BOOT = [(115, 574), (154, 578), (154, 600), (153, 619), (147, 634), (76, 636), (68, 625), (69, 608), (92, 599), (112, 590)]
UPPER_ARM = [(173, 296), (208, 297), (224, 312), (240, 338), (233, 364), (216, 373), (191, 367), (174, 348), (162, 320)]
FOREARM = [(202, 349), (226, 351), (224, 374), (211, 386), (188, 395), (177, 409), (160, 417), (143, 414), (134, 404), (135, 392), (149, 378), (165, 374), (188, 364)]

near_leg = {'hip': [184, 469], 'knee': [207, 539], 'ankle': [195, 586], 'sole': 639.5}
far_leg = {'hip': [127, 456], 'knee': [119, 536], 'ankle': [121, 587], 'sole': 631.5}
arm = {'shoulder': [182, 311], 'elbow': [207, 358], 'wrist': [157, 402]}
assets = {'sourceSize': [W, H], 'root': [172, 473], 'sourceGround': 640, 'legs': {'near': near_leg, 'far': far_leg}, 'arm': arm, 'parts': {}}


def save(name, im):
    bounds = im.getchannel('A').getbbox()
    if not bounds:
        raise ValueError(name)
    crop = im.crop(bounds)
    path = PARTS / (name+'.png')
    crop.save(path)
    assets['parts'][name] = {'x': bounds[0], 'y': bounds[1], 'width': crop.width, 'height': crop.height, 'src': 'data:image/png;base64,'+base64.b64encode(path.read_bytes()).decode('ascii')}


def darken(im, amount):
    ar = np.array(im)
    ar[:, :, :3] = np.clip(ar[:, :, :3].astype(float)*amount, 0, 255).astype('uint8')
    return Image.fromarray(ar)


def remap_limb(im, old_a, old_b, new_a, new_b):
    va = np.array(old_b)-old_a
    vb = np.array(new_b)-new_a
    angle = math.atan2(vb[1], vb[0])-math.atan2(va[1], va[0])
    scale = np.linalg.norm(vb)/np.linalg.norm(va)
    c, s = math.cos(angle)*scale, math.sin(angle)*scale
    m = np.array([[c, -s], [s, c]])
    inv = np.linalg.inv(m)
    translate = np.array(old_a)-inv@np.array(new_a)
    return im.transform((W, H), Image.Transform.AFFINE, (*inv[0], translate[0], *inv[1], translate[1]), Image.Resampling.BICUBIC)


near_thigh = extract(NEAR_THIGH)
save('nearThigh', near_thigh)
save('nearShin', extract(NEAR_SHIN))
save('nearBoot', extract(NEAR_BOOT))
save('farThigh', darken(remap_limb(near_thigh, near_leg['hip'], near_leg['knee'], far_leg['hip'], far_leg['knee']), .77))
save('farShin', darken(extract(FAR_SHIN), .85))
save('farBoot', darken(extract(FAR_BOOT), .84))
save('upperArm', extract(UPPER_ARM))
save('forearm', extract(FOREARM))

# Keep the coat and hanging pouches in front of the moving hips.
body_area = Image.new('L', (W, H))
draw = ImageDraw.Draw(body_area)
draw.rectangle((0, 0, W, 480), fill=255)
draw.polygon([(82, 380), (154, 394), (154, 450), (145, 500), (145, 546), (111, 553), (66, 546), (60, 491), (60, 438)], fill=255)
arr = np.array(image)
arr[:, :, 3] = np.minimum(arr[:, :, 3], np.array(body_area))
remove = np.array(Image.fromarray(np.maximum(np.array(mask(UPPER_ARM)), np.array(mask(FOREARM)))).filter(ImageFilter.MaxFilter(11)))
arr[:, :, 3] = np.where(remove > 0, 0, arr[:, :, 3])
arr[arr[:, :, 3] == 0, :3] = 0
body = Image.fromarray(arr)

# Small fabric patches cover areas originally hidden by the arm.
patched = Image.new('RGBA', (W, H))
random = np.random.default_rng(24)
cloth = np.clip(np.array([49, 36, 30])[None, None, :] + random.normal(0, 2.5, (138, 88, 1)), 0, 255).astype('uint8')
fabric = Image.fromarray(cloth).convert('RGBA')
patch = Image.new('RGBA', (W, H))
patch.paste(fabric, (132, 293))
patch_mask = mask([(147, 299), (175, 293), (201, 310), (213, 341), (208, 369), (187, 392), (177, 427), (146, 426), (137, 394), (146, 368)])
patch.putalpha(Image.fromarray(np.minimum(np.array(patch.getchannel('A')), np.array(patch_mask)).astype('uint8')))
patched.alpha_composite(patch)
blue = Image.new('RGBA', (W, H))
bd = ImageDraw.Draw(blue)
bd.polygon([(130, 377), (154, 377), (155, 417), (130, 416)], fill='#293b53')
bd.line([(142, 378), (145, 419)], fill='#a67630', width=3)
patched.alpha_composite(blue)
patched.alpha_composite(body)
save('body', patched)

small = {**assets, 'parts': {name: {k: v for k, v in part.items() if k != 'src'} for name, part in assets['parts'].items()}}
(OUT/'rig.json').write_text(json.dumps(small, ensure_ascii=False, indent=2), encoding='utf-8')
(OUT/'assets.js').write_text('/* Sprite layers extracted from source.png. */\nwindow.SIDE_WALK_ASSETS = '+json.dumps(assets, separators=(',', ':'))+';\n', encoding='utf-8')

sheet = Image.new('RGBA', (W*5, H*2), '#202b3e')
for i, (name, part) in enumerate(assets['parts'].items()):
    im = Image.open(PARTS/(name+'.png'))
    x, y = i%5*W, i//5*H
    sheet.alpha_composite(im, (x+part['x'], y+part['y']))
    ImageDraw.Draw(sheet).text((x+8, y+12), name, fill='white')
sheet.save(BASE/'side_parts_check.png')
print('Prepared', len(assets['parts']), 'sprite layers for JavaScript animation', flush=True)
