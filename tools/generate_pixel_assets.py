#!/usr/bin/env python3
"""Generate cohesive dark-warm Hi-Bit Pixel Art dungeon tiles & character/monster/projectile sprites.
Palette aligns with game/assets/ui/shop_bg.jpg and game/assets/monsters/forest_boss.png.
"""

import os
import random
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DUNGEON_DIR = os.path.join(ROOT, "game", "assets", "dungeon")
SPRITE_DIR = os.path.join(ROOT, "game", "assets", "sprites")
os.makedirs(DUNGEON_DIR, exist_ok=True)
os.makedirs(SPRITE_DIR, exist_ok=True)


def hex_rgba(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


# 暗暖奇幻 Hi-Bit 统一色板
C = {
    "trans": (0, 0, 0, 0),
    "ink": hex_rgba("#161013"),
    "ink_warm": hex_rgba("#241916"),
    "stone_0": hex_rgba("#231d1c"),
    "stone_1": hex_rgba("#2e2624"),
    "stone_2": hex_rgba("#3c322e"),
    "stone_3": hex_rgba("#4e413a"),
    "stone_hi": hex_rgba("#69584d"),
    "moss_0": hex_rgba("#283b25"),
    "moss_1": hex_rgba("#3c5933"),
    "moss_2": hex_rgba("#5a7d44"),
    "moss_hi": hex_rgba("#82a85a"),
    "wood_0": hex_rgba("#2c1a12"),
    "wood_1": hex_rgba("#4b2d1d"),
    "wood_2": hex_rgba("#6e4329"),
    "wood_hi": hex_rgba("#99623b"),
    "iron_0": hex_rgba("#292b33"),
    "iron_1": hex_rgba("#4c515e"),
    "iron_hi": hex_rgba("#7f8799"),
    "gold_0": hex_rgba("#7a4e17"),
    "gold_1": hex_rgba("#c98c2c"),
    "gold_2": hex_rgba("#f5c85b"),
    "gold_hi": hex_rgba("#fff0a8"),
    "red_0": hex_rgba("#5c161c"),
    "red_1": hex_rgba("#ad292f"),
    "red_hi": hex_rgba("#ff6b57"),
    "blue_0": hex_rgba("#152c5c"),
    "blue_1": hex_rgba("#2964b8"),
    "blue_2": hex_rgba("#52b3f2"),
    "blue_hi": hex_rgba("#ccf4ff"),
    "emerald_0": hex_rgba("#164a3b"),
    "emerald_1": hex_rgba("#2b8c6b"),
    "emerald_hi": hex_rgba("#7bf2b8"),
    "purple_0": hex_rgba("#371b4a"),
    "purple_1": hex_rgba("#6d3691"),
    "purple_2": hex_rgba("#b564e0"),
    "purple_hi": hex_rgba("#f0baff"),
    "slime_0": hex_rgba("#2f4f28"),
    "slime_1": hex_rgba("#4b7a38"),
    "slime_2": hex_rgba("#74ad4b"),
    "slime_hi": hex_rgba("#b8e079"),
    "cap_0": hex_rgba("#5c2a1b"),
    "cap_1": hex_rgba("#8f4328"),
    "cap_hi": hex_rgba("#c96b3e"),
    "cream": hex_rgba("#f5e3be"),
    "capy_0": hex_rgba("#593a24"),
    "capy_1": hex_rgba("#875b38"),
    "capy_2": hex_rgba("#b38052"),
    "capy_hi": hex_rgba("#d9ab7c"),
    "orange": hex_rgba("#f28b24"),
    "orange_hi": hex_rgba("#ffd266"),
}


def make_canvas(w, h):
    return Image.new("RGBA", (w, h), C["trans"])


def put(img, x, y, col):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), col)


def fill_rect(img, x, y, w, h, col):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            put(img, xx, yy, col)


def draw_ellipse_px(img, cx, cy, rx, ry, col):
    for y in range(int(cy - ry - 1), int(cy + ry + 2)):
        for x in range(int(cx - rx - 1), int(cx + rx + 2)):
            dx = (x - cx) / max(0.1, rx)
            dy = (y - cy) / max(0.1, ry)
            if dx * dx + dy * dy <= 1.0:
                put(img, x, y, col)


def add_pixel_outline(img, outline_col=C["ink"]):
    src = img.copy()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            if src.getpixel((x, y))[3] == 0:
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                    if 0 <= nx < w and 0 <= ny < h and src.getpixel((nx, ny))[3] > 180:
                        img.putpixel((x, y), outline_col)
                        break


def save_nearest(img, path, scale=1):
    out = img.resize((img.width * scale, img.height * scale), Image.NEAREST) if scale > 1 else img
    out.save(path)


def generate_dungeon_tiles():
    # 4 变体暗石苔藓地面 (32x32)
    for variant in range(4):
        rng = random.Random(100 + variant * 37)
        img = make_canvas(32, 32)
        fill_rect(img, 0, 0, 32, 32, C["stone_1"])
        # 石板拼接砖缝
        bricks = [
            (1, 1, 14, 14),
            (17, 1, 14, 14),
            (1, 17, 14, 14),
            (17, 17, 14, 14),
        ]
        for bx, by, bw, bh in bricks:
            base = C["stone_2"] if rng.random() < 0.65 else C["stone_1"]
            fill_rect(img, bx, by, bw, bh, base)
            # 左上高光 + 右下暗缝
            for xx in range(bx, bx + bw):
                put(img, xx, by, C["stone_3"])
                put(img, xx, by + bh - 1, C["stone_0"])
            for yy in range(by, by + bh):
                put(img, bx, yy, C["stone_3"])
                put(img, bx + bw - 1, yy, C["stone_0"])
            # 微小颗粒纹理
            for _ in range(10):
                px = rng.randint(bx + 1, bx + bw - 2)
                py = rng.randint(by + 1, by + bh - 2)
                put(img, px, py, rng.choice([C["stone_1"], C["stone_3"]]))

        # 变体装饰：苔藓与暖秋落叶
        if variant in (1, 2):
            for _ in range(variant * 4):
                mx, my = rng.randint(2, 28), rng.randint(2, 28)
                fill_rect(img, mx, my, 3, 2, C["moss_0"])
                put(img, mx + 1, my, C["moss_1"])
                if rng.random() < 0.5:
                    put(img, mx + 1, my - 1, C["moss_2"])
        elif variant == 3:
            for _ in range(4):
                lx, ly = rng.randint(4, 27), rng.randint(4, 27)
                put(img, lx, ly, C["wood_hi"])
                put(img, lx + 1, ly, C["cap_1"])
                put(img, lx, ly + 1, C["wood_1"])
        save_nearest(img, os.path.join(DUNGEON_DIR, f"floor_{variant}.png"))

    # 古石墙顶面 wall_top (32x32)
    wt = make_canvas(32, 32)
    fill_rect(wt, 0, 0, 32, 32, C["stone_0"])
    fill_rect(wt, 1, 1, 30, 30, C["stone_2"])
    fill_rect(wt, 2, 2, 28, 4, C["stone_hi"])
    fill_rect(wt, 2, 6, 28, 22, C["stone_3"])
    fill_rect(wt, 2, 27, 28, 3, C["stone_1"])
    for x in (10, 22):
        fill_rect(wt, x, 2, 1, 28, C["stone_0"])
    # 墙角苔藓
    fill_rect(wt, 3, 3, 5, 3, C["moss_1"])
    put(wt, 4, 3, C["moss_2"])
    fill_rect(wt, 23, 23, 5, 3, C["moss_0"])
    save_nearest(wt, os.path.join(DUNGEON_DIR, "wall_top.png"))

    # 古石墙立面 wall_face (32x32)
    wf = make_canvas(32, 32)
    fill_rect(wf, 0, 0, 32, 32, C["ink"])
    fill_rect(wf, 0, 0, 32, 8, C["stone_hi"])
    fill_rect(wf, 0, 8, 32, 2, C["stone_0"])
    for row in range(3):
        ry = 10 + row * 7
        offset = 8 if row % 2 else 0
        for col in range(3):
            rx = (col * 14 - offset) % 32
            fill_rect(wf, max(0, rx), ry, 12, 6, C["stone_2"] if (row + col) % 2 == 0 else C["stone_3"])
            fill_rect(wf, max(0, rx), ry, 12, 1, C["stone_hi"])
            fill_rect(wf, max(0, rx), ry + 5, 12, 1, C["stone_0"])
    fill_rect(wf, 4, 8, 4, 5, C["moss_1"])
    fill_rect(wf, 5, 10, 2, 4, C["moss_2"])
    save_nearest(wf, os.path.join(DUNGEON_DIR, "wall_face.png"))

    # 门：红符文封印石门 / 暖金开启拱门 (24x24 -> x2 = 48x48)
    for locked in (True, False):
        d = make_canvas(24, 24)
        fill_rect(d, 2, 2, 20, 20, C["stone_3"])
        fill_rect(d, 3, 3, 18, 18, C["stone_1"])
        fill_rect(d, 5, 5, 14, 16, C["wood_1"] if locked else C["gold_0"])
        if locked:
            fill_rect(d, 6, 6, 12, 14, C["wood_0"])
            # 铁条与红符文封印
            for y in (9, 15):
                fill_rect(d, 5, y, 14, 2, C["iron_1"])
            draw_ellipse_px(d, 12, 12, 4, 4, C["red_0"])
            draw_ellipse_px(d, 12, 12, 2.5, 2.5, C["red_1"])
            put(d, 12, 12, C["red_hi"])
        else:
            fill_rect(d, 6, 6, 12, 15, C["gold_1"])
            fill_rect(d, 8, 8, 8, 13, C["gold_2"])
            fill_rect(d, 10, 10, 4, 11, C["gold_hi"])
        add_pixel_outline(d)
        save_nearest(d, os.path.join(DUNGEON_DIR, "door_locked.png" if locked else "door_open.png"), scale=2)

    # 木箱 crate (16x16 -> x2 = 32x32)
    cr = make_canvas(16, 16)
    fill_rect(cr, 1, 1, 14, 14, C["wood_1"])
    fill_rect(cr, 2, 2, 12, 12, C["wood_2"])
    fill_rect(cr, 2, 2, 12, 2, C["wood_hi"])
    fill_rect(cr, 2, 12, 12, 2, C["wood_0"])
    # 铁箍与交叉斜撑
    for i in range(3, 13):
        put(cr, i, i, C["wood_0"])
        put(cr, i, 15 - i, C["wood_0"])
    for x in (2, 13):
        fill_rect(cr, x, 2, 1, 12, C["iron_1"])
    for y in (2, 13):
        fill_rect(cr, 2, y, 12, 1, C["iron_1"])
    for cx, cy in ((2, 2), (13, 2), (2, 13), (13, 13)):
        put(cr, cx, cy, C["iron_hi"])
    add_pixel_outline(cr)
    save_nearest(cr, os.path.join(DUNGEON_DIR, "crate.png"), scale=2)

    # 宝箱关/开 (24x24 -> x2 = 48x48)
    for is_open in (False, True):
        ch = make_canvas(24, 24)
        fill_rect(ch, 4, 10, 16, 10, C["wood_1"])
        fill_rect(ch, 5, 11, 14, 8, C["wood_2"])
        fill_rect(ch, 4, 10, 16, 2, C["gold_1"])
        fill_rect(ch, 4, 18, 16, 2, C["gold_0"])
        fill_rect(ch, 4, 10, 2, 10, C["gold_1"])
        fill_rect(ch, 18, 10, 2, 10, C["gold_1"])
        if not is_open:
            fill_rect(ch, 4, 6, 16, 5, C["wood_2"])
            fill_rect(ch, 5, 6, 14, 2, C["wood_hi"])
            fill_rect(ch, 10, 9, 4, 4, C["gold_2"])
            put(ch, 11, 10, C["gold_hi"])
        else:
            fill_rect(ch, 4, 3, 16, 4, C["wood_0"])
            fill_rect(ch, 5, 4, 14, 2, C["gold_1"])
            # 发光宝藏
            fill_rect(ch, 6, 8, 12, 4, C["gold_2"])
            fill_rect(ch, 8, 7, 8, 3, C["gold_hi"])
            put(ch, 10, 9, C["blue_2"])
            put(ch, 14, 9, C["emerald_hi"])
        add_pixel_outline(ch)
        save_nearest(ch, os.path.join(DUNGEON_DIR, "chest_open.png" if is_open else "chest_closed.png"), scale=2)

    # 森林古祭坛 shrine (24x24 -> x2 = 48x48)
    sh = make_canvas(24, 24)
    fill_rect(sh, 5, 17, 14, 4, C["stone_2"])
    fill_rect(sh, 7, 9, 10, 9, C["stone_3"])
    fill_rect(sh, 6, 7, 12, 3, C["stone_hi"])
    draw_ellipse_px(sh, 12, 6, 4, 4, C["emerald_0"])
    draw_ellipse_px(sh, 12, 6, 2.5, 2.5, C["emerald_1"])
    put(sh, 12, 5, C["emerald_hi"])
    put(sh, 12, 13, C["emerald_hi"])
    put(sh, 11, 14, C["emerald_1"])
    put(sh, 13, 14, C["emerald_1"])
    add_pixel_outline(sh)
    save_nearest(sh, os.path.join(DUNGEON_DIR, "shrine.png"), scale=2)

    # 蓝金传送门 portal (32x32 -> x2 = 64x64)
    pt = make_canvas(32, 32)
    draw_ellipse_px(pt, 16, 16, 12, 14, C["stone_3"])
    draw_ellipse_px(pt, 16, 16, 10, 12, C["gold_1"])
    draw_ellipse_px(pt, 16, 16, 8.5, 10.5, C["blue_0"])
    draw_ellipse_px(pt, 16, 16, 6.5, 8.5, C["blue_1"])
    draw_ellipse_px(pt, 16, 16, 4.5, 6.0, C["blue_2"])
    draw_ellipse_px(pt, 16, 15, 2.2, 3.2, C["blue_hi"])
    # 符文点缀
    for rx, ry in ((16, 3), (16, 29), (5, 16), (27, 16)):
        fill_rect(pt, rx - 1, ry - 1, 2, 2, C["gold_hi"])
    add_pixel_outline(pt)
    save_nearest(pt, os.path.join(DUNGEON_DIR, "portal.png"), scale=2)


def generate_sprites():
    # 1. 暗暖 Hi-Bit 森林苔藓史莱姆 2帧 (24x24 -> x2 = 48x48)
    for frame in (0, 1):
        sl = make_canvas(24, 24)
        cy = 15 if frame == 0 else 13
        rx = 8 if frame == 0 else 7
        ry = 6 if frame == 0 else 7
        draw_ellipse_px(sl, 12, cy, rx, ry, C["slime_0"])
        draw_ellipse_px(sl, 12, cy - 1, rx - 1.2, ry - 1.2, C["slime_1"])
        draw_ellipse_px(sl, 11, cy - 2, rx - 2.6, ry - 2.5, C["slime_2"])
        put(sl, 8, cy - 3, C["slime_hi"])
        put(sl, 9, cy - 4, C["slime_hi"])
        # 头顶小蘑菇帽
        draw_ellipse_px(sl, 14, cy - ry + 1, 3.8, 2.2, C["cap_1"])
        put(sl, 13, cy - ry, C["cream"])
        put(sl, 16, cy - ry + 1, C["cream"])
        # 眼睛（朝左）
        fill_rect(sl, 7, cy - 1, 2, 3, C["ink"])
        put(sl, 7, cy - 1, C["cream"])
        fill_rect(sl, 11, cy - 1, 2, 3, C["ink"])
        put(sl, 11, cy - 1, C["cream"])
        add_pixel_outline(sl)
        save_nearest(sl, os.path.join(SPRITE_DIR, f"slime_{frame}.png"), scale=2)

    # 2. 暗暖 Hi-Bit 发光蘑菇孢子射手 2帧 (24x24 -> x2 = 48x48)
    for frame in (0, 1):
        sp = make_canvas(24, 24)
        dy = 0 if frame == 0 else -2
        # 菌柄
        fill_rect(sp, 9, 13 + dy, 6, 7, C["wood_hi"])
        fill_rect(sp, 10, 13 + dy, 4, 7, C["cream"])
        # 紫色发光蘑菇伞
        draw_ellipse_px(sp, 12, 10 + dy, 8, 5, C["purple_0"])
        draw_ellipse_px(sp, 12, 9 + dy, 7, 4, C["purple_1"])
        draw_ellipse_px(sp, 11, 8 + dy, 5, 2.5, C["purple_2"])
        for bx, by in ((8, 9), (12, 7), (16, 10)):
            fill_rect(sp, bx, by + dy, 2, 2, C["purple_hi"])
        # 发光双眸
        fill_rect(sp, 9, 15 + dy, 2, 2, C["gold_hi"])
        fill_rect(sp, 13, 15 + dy, 2, 2, C["gold_hi"])
        add_pixel_outline(sp)
        save_nearest(sp, os.path.join(SPRITE_DIR, f"spore_{frame}.png"), scale=2)

    # 3. 违章建筑箭塔 turret (24x24 -> x2 = 48x48)
    tu = make_canvas(24, 24)
    fill_rect(tu, 5, 17, 14, 4, C["stone_2"])
    fill_rect(tu, 7, 11, 10, 7, C["wood_1"])
    fill_rect(tu, 8, 12, 8, 5, C["wood_2"])
    # 铁弩臂
    fill_rect(tu, 4, 8, 16, 3, C["iron_1"])
    fill_rect(tu, 5, 8, 14, 1, C["iron_hi"])
    fill_rect(tu, 10, 5, 4, 7, C["gold_1"])
    put(tu, 12, 4, C["gold_hi"])
    add_pixel_outline(tu)
    save_nearest(tu, os.path.join(SPRITE_DIR, "turret.png"), scale=2)

    # 4. 卡皮巴拉 capybara (24x24 -> x2 = 48x48)
    cp = make_canvas(24, 24)
    draw_ellipse_px(cp, 13, 15, 7, 5, C["capy_0"])
    draw_ellipse_px(cp, 13, 14, 6, 4, C["capy_1"])
    draw_ellipse_px(cp, 7, 11, 4.5, 3.8, C["capy_2"])
    fill_rect(cp, 3, 10, 3, 3, C["capy_0"]) # 呆萌方鼻头
    put(cp, 7, 10, C["ink"]) # 佛系小眼睛
    put(cp, 8, 10, C["ink"])
    # 小短腿
    fill_rect(cp, 8, 18, 2, 3, C["capy_0"])
    fill_rect(cp, 15, 18, 2, 3, C["capy_0"])
    # 头顶小橘子
    draw_ellipse_px(cp, 8, 6, 2.2, 2.0, C["orange"])
    put(cp, 8, 5, C["orange_hi"])
    put(cp, 8, 3, C["moss_hi"])
    add_pixel_outline(cp)
    save_nearest(cp, os.path.join(SPRITE_DIR, "capybara.png"), scale=2)

    # 5. 6 种锐利魔法弹幕 (16x16)
    projs = {
        "proj_player": (C["gold_0"], C["gold_2"], C["gold_hi"]),
        "proj_fire": (C["red_0"], C["red_1"], C["gold_hi"]),
        "proj_ice": (C["blue_0"], C["blue_2"], C["blue_hi"]),
        "proj_poison": (C["moss_0"], C["slime_2"], C["slime_hi"]),
        "proj_shock": (C["blue_1"], C["gold_2"], C["blue_hi"]),
        "proj_enemy": (C["purple_0"], C["purple_2"], C["red_hi"]),
    }
    for name, (outer, mid, core) in projs.items():
        pr = make_canvas(16, 16)
        draw_ellipse_px(pr, 8, 8, 5.2, 4.2, outer)
        draw_ellipse_px(pr, 8.5, 8, 3.8, 3.0, mid)
        draw_ellipse_px(pr, 9.5, 8, 2.0, 1.8, core)
        add_pixel_outline(pr)
        save_nearest(pr, os.path.join(SPRITE_DIR, f"{name}.png"))


def verify_all():
    expected_dungeon = [
        "floor_0.png", "floor_1.png", "floor_2.png", "floor_3.png",
        "wall_top.png", "wall_face.png", "door_locked.png", "door_open.png",
        "crate.png", "chest_closed.png", "chest_open.png", "shrine.png", "portal.png",
    ]
    expected_sprites = [
        "slime_0.png", "slime_1.png", "spore_0.png", "spore_1.png",
        "turret.png", "capybara.png",
        "proj_player.png", "proj_fire.png", "proj_ice.png",
        "proj_poison.png", "proj_shock.png", "proj_enemy.png",
    ]
    for folder, names in ((DUNGEON_DIR, expected_dungeon), (SPRITE_DIR, expected_sprites)):
        for n in names:
            p = os.path.join(folder, n)
            assert os.path.exists(p), f"Missing {p}"
            im = Image.open(p).convert("RGBA")
            alpha_max = im.getextrema()[3][1]
            assert alpha_max > 0, f"Empty alpha {p}"
    print(f"PASS: Generated & verified {len(expected_dungeon)} dungeon tiles + {len(expected_sprites)} pixel sprites.")


if __name__ == "__main__":
    generate_dungeon_tiles()
    generate_sprites()
    verify_all()
