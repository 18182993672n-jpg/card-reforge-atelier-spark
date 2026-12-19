from __future__ import annotations

import copy
import html
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(r"./")
OUT = ROOT / "output" / "七帧走路骨架"
OUT.mkdir(parents=True, exist_ok=True)
SOURCE = Path(r"./local-inputs/input-4ed79def.png")
W, H = 1882, 627
SCALE = 3
RIGHT = "#54C8FF"
LEFT = "#FFAF69"
CORE = "#DDE6F1"
BG = "#101720"
MUTED = "#91A1B5"
FONT = "C:/Windows/Fonts/msyh.ttc"
BOLD_FONT = "C:/Windows/Fonts/msyhbd.ttc"


# Coordinates use the original sprite sheet, with x local to each frame.
# Covered joints are visual estimates, rather than recovered rig data.
frames = [
    dict(origin=0, label="起始站姿", phase="双脚落地", head=[128, 225], neck=[134, 277],
         chest=[135, 311], waist=[138, 353], pelvis=[139, 407],
         right_shoulder=[109, 292], right_elbow=[94, 342], right_wrist=[76, 376],
         left_shoulder=[162, 296], left_elbow=[174, 339], left_wrist=[156, 365],
         right_hip=[125, 409], right_knee=[119, 479], right_ankle=[120, 525], right_ball=[98, 541], right_toe=[82, 542],
         left_hip=[153, 411], left_knee=[165, 480], left_ankle=[171, 526], left_ball=[152, 541], left_toe=[138, 542]),
    dict(origin=274, label="迈右脚", phase="右脚向前摆", head=[130, 228], neck=[138, 279],
         chest=[140, 313], waist=[141, 354], pelvis=[142, 406],
         right_shoulder=[116, 292], right_elbow=[107, 328], right_wrist=[69, 325],
         left_shoulder=[171, 298], left_elbow=[186, 338], left_wrist=[200, 365],
         right_hip=[128, 408], right_knee=[116, 468], right_ankle=[109, 495], right_ball=[85, 508], right_toe=[69, 508],
         left_hip=[156, 410], left_knee=[175, 478], left_ankle=[196, 530], left_ball=[176, 541], left_toe=[158, 542]),
    dict(origin=539, label="迈右脚", phase="右脚迈出 · 脚尖抬起", head=[132, 230], neck=[141, 280],
         chest=[145, 315], waist=[146, 356], pelvis=[148, 407],
         right_shoulder=[119, 294], right_elbow=[110, 333], right_wrist=[86, 363],
         left_shoulder=[174, 299], left_elbow=[203, 344], left_wrist=[214, 378],
         right_hip=[134, 410], right_knee=[108, 477], right_ankle=[91, 520], right_ball=[59, 515], right_toe=[33, 503],
         left_hip=[162, 411], left_knee=[199, 475], left_ankle=[221, 519], left_ball=[201, 537], left_toe=[184, 538]),
    dict(origin=800, label="迈右脚", phase="右脚支撑 · 左脚后抬", head=[130, 230], neck=[141, 280],
         chest=[148, 315], waist=[150, 356], pelvis=[157, 408],
         right_shoulder=[121, 294], right_elbow=[120, 338], right_wrist=[114, 369],
         left_shoulder=[172, 299], left_elbow=[173, 343], left_wrist=[139, 379],
         right_hip=[144, 410], right_knee=[151, 481], right_ankle=[145, 528], right_ball=[123, 542], right_toe=[104, 542],
         left_hip=[170, 411], left_knee=[192, 466], left_ankle=[215, 477], left_ball=[199, 503], left_toe=[190, 514]),
    dict(origin=1070, label="迈左脚", phase="左脚迈出 · 脚尖抬起", head=[126, 229], neck=[133, 278],
         chest=[140, 313], waist=[140, 354], pelvis=[143, 407],
         right_shoulder=[113, 292], right_elbow=[105, 330], right_wrist=[65, 324],
         left_shoulder=[171, 297], left_elbow=[197, 340], left_wrist=[217, 372],
         right_hip=[157, 410], right_knee=[183, 472], right_ankle=[200, 509], right_ball=[180, 533], right_toe=[164, 536],
         left_hip=[129, 409], left_knee=[108, 469], left_ankle=[89, 516], left_ball=[61, 506], left_toe=[33, 492]),
    dict(origin=1332, label="迈左脚", phase="左脚支撑 · 右脚后抬", head=[132, 229], neck=[140, 279],
         chest=[144, 314], waist=[146, 355], pelvis=[153, 408],
         right_shoulder=[116, 293], right_elbow=[108, 339], right_wrist=[80, 353],
         left_shoulder=[173, 298], left_elbow=[192, 345], left_wrist=[203, 386],
         right_hip=[166, 410], right_knee=[180, 469], right_ankle=[206, 482], right_ball=[194, 507], right_toe=[185, 520],
         left_hip=[140, 411], left_knee=[153, 480], left_ankle=[147, 529], left_ball=[127, 543], left_toe=[109, 543]),
]
last = copy.deepcopy(frames[0])
last.update(origin=1601, label="回到站姿", phase="双脚落地 · 接回第 1 帧")
frames.append(last)


def rgba(color, alpha=255):
    color = color.lstrip("#")
    return tuple(int(color[i:i+2], 16) for i in (0, 2, 4)) + (alpha,)


def polygon(points, fill, outline=None, width=1):
    return dict(kind="polygon", points=points, fill=fill, outline=outline, width=width)


def line(points, color, width):
    return dict(kind="line", points=points, color=color, width=width)


def circle(p, radius, color, width=2, fill=None):
    return dict(kind="circle", p=p, radius=radius, color=color, width=width, fill=fill)


def bone(a, b, color, radius=8, stroke=2.2):
    dx, dy = b[0] - a[0], b[1] - a[1]
    length = math.hypot(dx, dy)
    if length < 1:
        return []
    nx, ny = -dy / length, dx / length
    r = min(radius, length * .22)
    mid = (a[0] + dx * .28, a[1] + dy * .28)
    points = [a, (mid[0] + nx*r, mid[1] + ny*r), b,
              (mid[0] - nx*r, mid[1] - ny*r)]
    return [polygon(points, rgba(color, 44), rgba(color), stroke),
            line([a, b], rgba(color, 235), 1.2)]


def frame_shapes(f):
    shapes = []
    def p(name):
        xy = f[name]
        return (xy[0] + f["origin"], xy[1])

    # Head is a rotation control, with a small tick indicating facing left.
    shapes += bone(p("neck"), p("head"), CORE, radius=7)
    shapes += [circle(p("head"), 43, rgba(CORE), 2.5),
               line([(p("head")[0]-43, p("head")[1]),
                     (p("head")[0]-55, p("head")[1])], rgba(CORE), 2.8),
               circle(p("head"), 3, rgba(CORE), 1, rgba(CORE))]

    # Draw arms and legs behind the neutral axial rig.
    for side, color in [("right", RIGHT), ("left", LEFT)]:
        for names in [("shoulder", "elbow"), ("elbow", "wrist")]:
            shapes += bone(p(side+"_"+names[0]), p(side+"_"+names[1]), color, 7)
        for names in [("hip", "knee"), ("knee", "ankle")]:
            shapes += bone(p(side+"_"+names[0]), p(side+"_"+names[1]), color, 10)
        shapes += bone(p(side+"_ankle"), p(side+"_ball"), color, 5.5)
        shapes += bone(p(side+"_ball"), p(side+"_toe"), color, 3.5, 2)

    shapes += [line([p("right_shoulder"), p("neck"), p("left_shoulder")], rgba(CORE), 2.3),
               line([p("right_hip"), p("pelvis"), p("left_hip")], rgba(CORE), 2.3)]
    for a, b in [("neck", "chest"), ("chest", "waist"), ("waist", "pelvis")]:
        shapes += bone(p(a), p(b), CORE, 8)
    for name in ["neck", "chest", "waist", "pelvis"]:
        shapes += [circle(p(name), 4.4, rgba(CORE), 2, rgba(BG))]
    for side, color in [("right", RIGHT), ("left", LEFT)]:
        for name in ["shoulder", "elbow", "wrist", "hip", "knee", "ankle", "ball", "toe"]:
            radius = 4.7 if name in ["hip", "knee", "ankle", "shoulder"] else 3.4
            shapes += [circle(p(side+"_"+name), radius, rgba(color), 2, rgba(BG))]
    return shapes


shapes = [shape for frame in frames for shape in frame_shapes(frame)]


def render_shapes(shapes, size, offset=(0, 0), scale=SCALE):
    canvas = Image.new("RGBA", (size[0]*scale, size[1]*scale), (0,0,0,0))
    d = ImageDraw.Draw(canvas)
    def p(xy):
        return ((xy[0]+offset[0])*scale, (xy[1]+offset[1])*scale)
    for sh in shapes:
        if sh["kind"] == "polygon":
            coords = [p(xy) for xy in sh["points"]]
            d.polygon(coords, fill=sh["fill"])
            if sh["outline"]:
                d.line(coords + [coords[0]], fill=sh["outline"], width=round(sh["width"]*scale), joint="curve")
        elif sh["kind"] == "line":
            d.line([p(xy) for xy in sh["points"]], fill=sh["color"], width=max(1,round(sh["width"]*scale)), joint="curve")
        else:
            x, y = p(sh["p"])
            r = sh["radius"]*scale
            d.ellipse((x-r,y-r,x+r,y+r), fill=sh["fill"], outline=sh["color"], width=max(1,round(sh["width"]*scale)))
    return canvas


def svg_color(c, attr="stroke"):
    if c is None:
        return f'{attr}="none"'
    s = f'{attr}="#{c[0]:02x}{c[1]:02x}{c[2]:02x}"'
    if c[3] != 255:
        s += f' {attr}-opacity="{c[3]/255:.4f}"'
    return s


def svg_shapes(shapes):
    result = []
    for sh in shapes:
        if sh["kind"] == "polygon":
            pts = " ".join(f"{x:.2f},{y:.2f}" for x,y in sh["points"])
            result.append(f'<polygon points="{pts}" {svg_color(sh["fill"],"fill")} {svg_color(sh["outline"])} stroke-width="{sh["width"]}"/>')
        elif sh["kind"] == "line":
            pts = " ".join(f"{x:.2f},{y:.2f}" for x,y in sh["points"])
            result.append(f'<polyline points="{pts}" fill="none" {svg_color(sh["color"])} stroke-width="{sh["width"]}"/>')
        else:
            x,y = sh["p"]
            result.append(f'<circle cx="{x}" cy="{y}" r="{sh["radius"]}" {svg_color(sh["fill"],"fill")} {svg_color(sh["color"])} stroke-width="{sh["width"]}"/>')
    return "\n".join(result)


def svg_text(x,y,text,size,color=CORE,center=False,bold=False):
    anchor = ' text-anchor="middle"' if center else ''
    weight = ' font-weight="700"' if bold else ''
    return f'<text x="{x}" y="{y}" fill="{color}" font-size="{size}" font-family="Microsoft YaHei, sans-serif"{anchor}{weight}>{html.escape(text)}</text>'


transparent_hi = render_shapes(shapes,(W,H))
transparent_hi.resize((W,H), Image.Resampling.LANCZOS).save(OUT / "七帧走路-纯骨架-透明.png")

svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" stroke-linejoin="round" stroke-linecap="round">\n'
svg += '<title>七帧走路骨架：第 2、3、4 帧迈右脚，第 5、6 帧迈左脚</title>\n'
svg += '<desc>蓝色为右侧骨骼，橙色为左侧骨骼。关节位置根据原图估算。脚部链为踝、脚掌、脚尖。</desc>\n'
for index, f in enumerate(frames,1):
    svg += f'<g id="frame-{index}" aria-label="第 {index} 帧 {f["label"]}">\n{svg_shapes(frame_shapes(f))}\n</g>\n'
svg += '</svg>'
(OUT / "七帧走路-纯骨架-可编辑.svg").write_text(svg,encoding="utf-8")

# A readable reference sheet; its bones preserve source x coordinates.
SHEET_H = 665
sheet = Image.new("RGBA",(W*SCALE,SHEET_H*SCALE),rgba(BG))
shift_y = -6
sheet.alpha_composite(render_shapes(shapes,(W,SHEET_H),(0,shift_y)))
d = ImageDraw.Draw(sheet)


def text_at(x,y,text,size=24,color=CORE,center=False,bold=False):
    font = ImageFont.truetype(BOLD_FONT if bold else FONT,round(size*SCALE))
    d.text((x*SCALE,y*SCALE), text, font=font, fill=color, anchor="mm" if center else "lm")


text_at(35,39,"七帧走路 · 骨架参考",30,bold=True)
text_at(36,81,"髋 → 膝 → 踝 → 脚掌 → 脚尖",20,MUTED)
text_at(1100,39,"← 行走方向",22,MUTED)
d.line((1355*SCALE,39*SCALE,1393*SCALE,39*SCALE),fill=RIGHT,width=4*SCALE)
text_at(1406,39,"右侧 / 右脚",21,RIGHT)
d.line((1600*SCALE,39*SCALE,1638*SCALE,39*SCALE),fill=LEFT,width=4*SCALE)
text_at(1651,39,"左侧 / 左脚",21,LEFT)
# Right-align the coordinate note.
note_font = ImageFont.truetype(FONT,17*SCALE)
d.text((1848*SCALE,81*SCALE),"关节位置按原图估算",font=note_font,fill=MUTED,anchor="rm")
d.line((35*SCALE,107*SCALE,1848*SCALE,107*SCALE),fill="#2C3746",width=SCALE)

for index, f in enumerate(frames,1):
    center = (index-.5)*W/7
    color = RIGHT if index in (2,3,4) else LEFT if index in (5,6) else CORE
    text_at(center,135,f"第 {index} 帧",22,MUTED,center=True)
    text_at(center,584,f["label"],24,color,center=True,bold=True)
    text_at(center,617,f["phase"],17,MUTED,center=True)
    d.line(((center-100)*SCALE,552*SCALE,(center+100)*SCALE,552*SCALE),fill="#354254",width=SCALE)
    if index < 7:
        xx=index*W/7
        d.line((xx*SCALE,126*SCALE,xx*SCALE,643*SCALE),fill="#24303E",width=SCALE)

sheet.resize((W,SHEET_H),Image.Resampling.LANCZOS).convert("RGB").save(OUT / "七帧走路-骨架参考图.png")

data = dict(source_image=str(SOURCE),canvas=dict(width=W,height=H),
            colors=dict(right=RIGHT,left=LEFT,core=CORE),
            coordinate_note="Each x is local to its frame origin. All y use original-image coordinates. Covered joints are manually estimated.",
            frames=frames)
(OUT / "七帧骨架-关节坐标.json").write_text(json.dumps(data,ensure_ascii=False,indent=2),encoding="utf-8")

# Internal visual check only: ensure joint placement follows the source limbs.
original = Image.open(SOURCE).convert("RGBA").resize((W*SCALE,H*SCALE),Image.Resampling.NEAREST)
original = Image.alpha_composite(Image.new("RGBA",original.size,rgba(BG)),original)
overlay = Image.alpha_composite(original,transparent_hi)
overlay.resize((W,H),Image.Resampling.LANCZOS).convert("RGB").save(ROOT / "tmp" / "rig-bones" / "骨架位置校对.png")
print(json.dumps({"output":str(OUT),"frames":len(frames),"files":[p.name for p in OUT.iterdir()]},ensure_ascii=False))
