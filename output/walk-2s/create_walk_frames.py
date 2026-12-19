"""Create a five-frame walking loop by deforming the supplied RGBA sprite."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import math
import zipfile

OUT = Path(__file__).resolve().parent
SOURCE = Path(r'./local-inputs/input-df58ab9a.png')
sprite = Image.open(SOURCE).convert('RGBA')
PAD = 40
W, H = sprite.width + PAD * 2, sprite.height + PAD * 2
source = Image.new('RGBA', (W, H))
source.alpha_composite(sprite, (PAD, PAD))


def smooth(a, b, value):
    z = min(1.0, max(0.0, (value - a) / (b - a)))
    return z * z * (3 - 2 * z)


def motion(x, y, phase):
    """Continuous skinning: hips, legs, shoulders, head, and feather."""
    x -= PAD
    y -= PAD
    s, c = math.sin(phase), math.cos(phase)
    body = 1 - smooth(535, 629, y)
    dx = 2.6 * s * body
    dy = -4.0 * (s * s) * body

    leg = smooth(512, 555, y)
    right = smooth(151, 179, x)
    left = 1 - right
    ankle = smooth(535, 600, y)
    # Opposite leg phases: a planted foot and a lifting, passing foot.
    lift_left = max(0.0, s)
    lift_right = max(0.0, -s)
    dx += leg * ankle * (left * (5.5 * s + 3.0 * c) + right * (5.5 * s - 3.0 * c))
    dy += leg * (
        left * (-25.0 * lift_left + 5.0 * c + (y - 576) * 0.07 * c)
        + right * (-25.0 * lift_right - 5.0 * c - (y - 576) * 0.07 * c)
    )
    # Forearms move opposite to their corresponding legs, attached at shoulders.
    arm_height = smooth(280, 327, y) * (1 - smooth(451, 475, y))
    inner_left = 114 - 0.23 * max(0.0, min(160.0, y - 290))
    inner_right = 217 + 0.24 * max(0.0, min(160.0, y - 290))
    left_arm = (1 - smooth(inner_left - 15, inner_left + 1, x)) * arm_height
    right_arm = smooth(inner_right - 1, inner_right + 15, x) * arm_height
    wrist = smooth(292, 421, y)
    dx += wrist * (-4.8 * c * left_arm + 4.8 * c * right_arm)
    dy += wrist * (13.0 * c * left_arm - 13.0 * c * right_arm)

    head = 1 - smooth(250, 299, y)
    dx += head * 1.5 * math.sin(phase - 0.22)
    dy += head * 0.9 * math.sin(2 * phase - 0.3)
    feather = smooth(223, 264, x) * (1 - smooth(82, 144, y))
    dx += feather * 2.3 * math.sin(phase - 0.6)
    return x + PAD + dx, y + PAD + dy


def inverse(tx, ty, phase):
    x, y = tx, ty
    for _ in range(10):
        px, py = motion(x, y, phase)
        x += tx - px
        y += ty - py
    return x, y


def frame(phase):
    # A fine inverse mesh preserves the image and avoids layer-cut seams.
    step = 9
    xs = list(range(0, W, step)) + [W]
    ys = list(range(0, H, step)) + [H]
    points = {(x, y): inverse(x, y, phase) for y in ys for x in xs}
    mesh = []
    for yi in range(len(ys) - 1):
        for xi in range(len(xs) - 1):
            x0, x1, y0, y1 = xs[xi], xs[xi + 1], ys[yi], ys[yi + 1]
            quad = points[x0, y0] + points[x0, y1] + points[x1, y1] + points[x1, y0]
            mesh.append(((x0, y0, x1, y1), quad))
    return source.transform((W, H), Image.Transform.MESH, mesh, Image.Resampling.BICUBIC)


frames = [frame(2 * math.pi * i / 5) for i in range(5)]
for i, im in enumerate(frames, 1):
    im.resize((W * 2, H * 2), Image.Resampling.NEAREST).save(OUT / f'walk-{i:02d}.png')

background = '#e8edf3'
previews = []
for i, im in enumerate(frames):
    bg = Image.new('RGBA', (W, H), background)
    draw = ImageDraw.Draw(bg)
    width = 85 - 4 * math.sin(2 * math.pi * i / 5) ** 2
    cx, ground = PAD + 163, PAD + 638
    draw.ellipse((cx - width, ground - 6, cx + width, ground + 8), fill='#d1d9e2')
    bg.alpha_composite(im)
    previews.append(bg.convert('RGB'))

# One shared palette avoids flickering colors between animation frames.
palette_source = Image.new('RGB', (W * 5, H))
for i, im in enumerate(previews):
    palette_source.paste(im, (i * W, 0))
palette = palette_source.quantize(colors=255)
gif_frames = [im.quantize(palette=palette, dither=Image.Dither.NONE) for im in previews]
gif_frames[0].save(OUT / 'walk-2s.gif', save_all=True, append_images=gif_frames[1:],
                   duration=[400] * 5, loop=0, disposal=2, optimize=False)

margin, header = 12, 48
sheet = Image.new('RGB', (W * 5 + margin * 6, H + header + margin * 2), '#f5f7fa')
draw = ImageDraw.Draw(sheet)
try:
    font = ImageFont.truetype(r'C:\Windows\Fonts\arial.ttf', 24)
except OSError:
    font = ImageFont.load_default()
for i, im in enumerate(previews):
    px = margin + i * (W + margin)
    sheet.paste(im, (px, header + margin))
    draw.text((px + 12, 15), f'{i + 1:02d}  |  {i * 0.4:.1f}s', font=font, fill='#354154')
sheet.save(OUT / 'walk-storyboard.png')

with zipfile.ZipFile(OUT / 'walk-five-frames.zip', 'w', zipfile.ZIP_DEFLATED) as archive:
    for i in range(1, 6):
        archive.write(OUT / f'walk-{i:02d}.png', f'walk-{i:02d}.png')

gif = Image.open(OUT / 'walk-2s.gif')
durations = []
for i in range(gif.n_frames):
    gif.seek(i)
    durations.append(gif.info['duration'])
assert gif.n_frames == 5 and sum(durations) == 2000
assert all(Image.open(OUT / f'walk-{i:02d}.png').mode == 'RGBA' for i in range(1, 6))
print(f'Created 5 transparent PNG frames, storyboard, ZIP, and {sum(durations)} ms looping GIF.')
