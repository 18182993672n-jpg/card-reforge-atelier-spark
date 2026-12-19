"""Draw stage 2 pixel sprites, mine tiles and icons with Pillow."""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter


ASSET_DIR = Path(__file__).resolve().parents[1] / "game" / "assets"
PALETTE = {
    "ink": "#1b1320", "leather": "#52303a", "boot": "#392431",
    "skin_shadow": "#a6614e", "skin": "#d69a70", "skin_light": "#ffcb93",
    "linen": "#f5dfb5", "hair": "#623b3d",
    "gold_shadow": "#815037", "bronze": "#aa713d", "gold": "#dfa84f",
    "gold_light": "#f9d88c", "gold_glint": "#fff1bb",
    "red_shadow": "#652637", "red": "#a03943", "red_light": "#df6950", "ember": "#f3965f",
    "blue_shadow": "#253b5a", "blue": "#395d80", "blue_light": "#6395ab",
    "ice_shadow": "#353c67", "ice": "#596b9b", "ice_light": "#9cc8d4",
    "green_shadow": "#314137", "green": "#4b6250", "green_light": "#889465",
    "violet_shadow": "#402a51", "violet": "#6d4677", "violet_light": "#a775a0",
    "crystal_dark": "#3e305d", "crystal": "#7655a0", "crystal_light": "#b67ac7",
    "crystal_glow": "#edb7e0",
    "stone_deep": "#111221", "stone_shadow": "#18192a", "stone": "#222337",
    "stone_light": "#2b2c43", "stone_edge": "#3c3a52",
    "fur_shadow": "#3b2a35", "fur": "#65424a", "fur_light": "#97615a",
}


class Pixels:
    def __init__(self, size, background=None):
        fill = (0, 0, 0, 0) if background is None else PALETTE[background]
        self.image = Image.new("RGBA", (size, size), fill)
        self.draw = ImageDraw.Draw(self.image)

    def box(self, bounds, color):
        self.draw.rectangle(bounds, fill=PALETTE[color])

    def poly(self, vertices, color):
        self.draw.polygon(vertices, fill=PALETTE[color])

    def line(self, vertices, color):
        self.draw.line(vertices, fill=PALETTE[color])

    def dots(self, positions, color):
        self.draw.point(positions, fill=PALETTE[color])

    def outlined(self):
        alpha = self.image.getchannel("A")
        outline = Image.new("RGBA", self.image.size, PALETTE["ink"])
        outline.putalpha(alpha.filter(ImageFilter.MaxFilter(3)))
        outline.alpha_composite(self.image)
        return outline


def draw_headwear(art, person):
    if person == "hero":
        art.poly([(14, 8), (16, 4), (20, 1), (20, 4), (18, 7), (16, 8)], "linen")
        art.line([(16, 8), (19, 4), (20, 2)], "gold_light")
        art.poly([(8, 8), (9, 5), (11, 4), (15, 4), (17, 8)], "blue")
        art.line([(9, 6), (11, 5), (14, 5)], "blue_light")
        art.box((8, 7, 16, 8), "gold_shadow")
        art.line([(10, 7), (12, 7)], "gold_light")
        art.poly([(5, 9), (8, 8), (16, 8), (19, 9), (19, 10), (6, 10)], "blue_shadow")
        art.line([(6, 9), (12, 9)], "blue_light")
    elif person == "cust_fire":
        art.poly([(7, 10), (8, 6), (11, 4), (14, 5), (16, 8), (17, 12), (14, 12),
                  (13, 9), (9, 9), (8, 11)], "red_shadow")
        art.line([(8, 9), (9, 6), (11, 5), (13, 6)], "red_light")
        art.poly([(13, 6), (13, 4), (15, 2), (15, 4), (16, 5), (15, 7)], "ember")
        art.dots([(14, 5), (14, 6)], "gold_light")
    elif person == "cust_ice":
        art.poly([(7, 9), (9, 7), (10, 4), (14, 1), (15, 2), (14, 4), (16, 8), (18, 9),
                  (17, 10), (7, 10)], "ice_shadow")
        art.poly([(8, 8), (10, 7), (11, 4), (14, 2), (13, 5), (15, 8)], "ice")
        art.line([(10, 7), (11, 5), (13, 3)], "ice_light")
        art.line([(7, 9), (13, 9), (15, 8)], "linen")
        art.dots([(14, 8), (16, 9)], "gold_light")
    elif person == "cust_rich":
        art.box((9, 3, 16, 8), "gold_shadow")
        art.box((8, 4, 15, 8), "leather")
        art.line([(9, 4), (15, 4)], "bronze")
        art.box((8, 7, 16, 8), "bronze")
        art.box((6, 9, 18, 10), "leather")
        art.line([(6, 9), (15, 9)], "gold")
        art.dots([(12, 7), (13, 7)], "gold_light")
    elif person == "cust_gag":
        art.poly([(6, 5), (8, 4), (10, 6), (12, 7), (14, 5), (16, 4), (19, 5), (17, 7),
                  (16, 10), (8, 10), (8, 7)], "violet")
        art.poly([(12, 8), (15, 5), (18, 5), (16, 7), (15, 9)], "gold")
        art.line([(8, 5), (10, 7), (11, 8)], "violet_light")
        art.line([(8, 9), (15, 9)], "gold_shadow")
        art.box((5, 5, 6, 6), "gold_light")
        art.box((18, 5, 19, 6), "gold_light")
    else:
        art.poly([(7, 10), (8, 7), (11, 4), (14, 5), (17, 7), (17, 13), (14, 14),
                  (13, 9), (10, 8)], "green_shadow")
        art.line([(8, 9), (10, 6), (12, 5), (15, 7)], "green_light")
        art.poly([(14, 7), (16, 7), (16, 11), (15, 12), (14, 10)], "green")


def draw_person(person, frame, colors):
    shadow, cloth, trim = colors
    art = Pixels(24)
    rear_boot, lead_boot = (
        ((13, 19, 17, 21), (8, 20, 11, 22))
        if frame == 0 else ((8, 19, 11, 21), (12, 20, 16, 22))
    )
    art.box(rear_boot, "boot")
    art.box(lead_boot, "leather")
    x, y = lead_boot[:2]
    art.line([(x, y), (x + 2, y)], "bronze")

    art.poly([(10, 12), (14, 12), (17, 15), (17, 20), (9, 20), (8, 17)], shadow)
    art.poly([(10, 13), (14, 13), (15, 16), (14, 19), (9, 19), (9, 15)], cloth)
    art.line([(10, 13), (10, 15), (9, 17)], trim)
    art.line([(10, 19), (14, 19)], trim)

    if person == "hero":
        art.poly([(11, 14), (14, 14), (15, 19), (14, 20), (10, 20), (10, 16)], "gold_shadow")
        art.box((11, 15, 13, 19), "gold")
        art.line([(11, 16), (11, 19)], "gold_light")
        art.box((12, 17, 14, 18), "blue")
        art.dots([(13, 17)], "blue_light")
    elif person == "cust_fire":
        art.line([(14, 14), (13, 16), (13, 19)], "ember")
        art.dots([(11, 18), (15, 19)], "red_light")
    elif person == "cust_ice":
        art.poly([(10, 13), (13, 13), (14, 14), (12, 16), (10, 15)], "ice_light")
        art.line([(12, 17), (13, 16), (12, 19)], "linen")
    elif person == "cust_rich":
        art.poly([(10, 13), (14, 13), (12, 17)], "linen")
        art.box((11, 14, 13, 14), "red_shadow")
        art.dots([(13, 16), (13, 18)], "gold_light")
    elif person == "cust_gag":
        art.poly([(9, 13), (15, 13), (14, 15), (12, 14), (10, 16)], "gold")
        art.dots([(12, 16), (12, 18)], "gold_light")
    else:
        art.line([(13, 14), (11, 16), (11, 18)], "leather")
        art.box((14, 17, 17, 19), "boot")
        art.box((15, 17, 17, 18), "bronze")
        art.dots([(16, 18)], "gold_light")

    hand_x = 7 if frame == 0 else 14
    art.box((hand_x, 15, hand_x + 2, 17), cloth)
    art.box((hand_x, 17, hand_x + 1, 18), "skin_shadow")
    art.dots([(hand_x, 17)], "skin_light")
    art.poly([(9, 8), (14, 8), (15, 11), (14, 13), (12, 14), (9, 13), (7, 12),
              (7, 11), (8, 11)], "skin_shadow")
    art.poly([(9, 9), (13, 9), (13, 11), (12, 12), (8, 12), (8, 11)], "skin")
    art.box((13, 10, 14, 12), "hair")
    draw_headwear(art, person)
    art.dots([(9, 11)], "ink")
    art.dots([(8, 11)], "skin_light")
    return art.outlined()


def draw_crystal(art, x, y, height, half_width, warm=False):
    tip = (x + 1, y)
    left = (x - half_width, y + height // 2)
    right = (x + half_width, y + height // 2)
    bottom = (x, y + height)
    middle = (x, y + height // 2)
    dark, color, light, glow = (
        ("gold_shadow", "gold", "gold_light", "gold_glint") if warm else
        ("crystal_dark", "crystal", "crystal_light", "crystal_glow")
    )
    art.poly([tip, right, bottom, left], dark)
    art.poly([tip, middle, bottom, left], color)
    art.poly([tip, right, middle], light)
    art.dots([tip], glow)


def draw_golem(frame):
    art = Pixels(24)
    art.poly([(5, 19), (10, 18), (11, 21), (9, 22), (4, 22)], "stone_light")
    art.box((13, 19 + frame, 18, 20 + frame), "stone_edge")
    art.poly([(7, 9), (11, 6), (16, 7), (19, 10), (18, 16), (15, 20),
              (8, 19), (5, 16), (5, 12)], "stone")
    art.poly([(7, 10), (11, 8), (15, 9), (16, 13), (13, 17), (8, 17),
              (6, 14)], "stone_edge")
    art.poly([(3, 12 + frame), (7, 11 + frame), (9, 14 + frame),
              (7, 17 + frame), (3, 16 + frame)], "stone_light")
    art.line([(4, 13 + frame), (6, 12 + frame), (7, 13 + frame)], "violet")
    draw_crystal(art, 15, 3, 9, 3)
    draw_crystal(art, 19, 8, 7, 2)
    draw_crystal(art, 11, 12, 6, 2)
    art.line([(7, 10), (10, 10)], "crystal_glow")
    art.dots([(8, 15), (14, 18)], "violet_light")
    return art.outlined()


def draw_bat(frame):
    art = Pixels(24)
    wing_y = 5 if frame == 0 else 13
    for direction in (-1, 1):
        wing = [(0, 11), (5, wing_y + 1), (9, wing_y), (10, wing_y + 4),
                (7, wing_y + 3), (6, wing_y + 6), (3, 14), (1, 16)]
        art.poly([(11 + direction * x, y) for x, y in wing], "violet_shadow")
        vein = [(9, wing_y + 1), (5, wing_y + 2), (2, 12)]
        art.line([(11 + direction * x, y) for x, y in vein], "violet_light")
    art.poly([(8, 11), (8, 7), (10, 9), (12, 9), (14, 7), (14, 11), (15, 14),
              (13, 18), (10, 18), (7, 15)], "fur_shadow")
    art.poly([(9, 11), (12, 10), (13, 13), (12, 16), (9, 16), (8, 14)], "violet")
    art.dots([(9, 12), (12, 12)], "crystal_glow")
    art.dots([(9, 15), (12, 15)], "linen")
    draw_crystal(art, 11, 16, 4, 1)
    return art.outlined()


def draw_boss():
    art = Pixels(24)
    art.poly([(5, 18), (10, 17), (11, 21), (9, 22), (3, 22)], "gold_shadow")
    art.poly([(13, 17), (18, 17), (20, 22), (14, 22), (12, 21)], "gold_shadow")
    art.line([(4, 21), (8, 21), (10, 20)], "gold")
    art.line([(14, 20), (17, 20), (19, 21)], "bronze")
    art.poly([(7, 8), (16, 8), (19, 11), (18, 17), (15, 20), (9, 20), (5, 16),
              (5, 11)], "leather")
    art.poly([(7, 10), (11, 9), (16, 10), (16, 15), (14, 18), (9, 18), (7, 15)], "gold_shadow")
    art.line([(7, 11), (10, 10), (13, 10), (16, 11)], "gold")
    art.poly([(3, 8), (7, 9), (7, 14), (5, 18), (2, 17), (1, 14)], "gold_shadow")
    art.poly([(17, 9), (21, 8), (22, 14), (21, 17), (18, 18), (16, 14)], "gold_shadow")
    draw_crystal(art, 4, 5, 9, 3, warm=True)
    draw_crystal(art, 19, 4, 10, 3, warm=True)
    draw_crystal(art, 11, 11, 8, 3)
    art.poly([(9, 4), (12, 3), (15, 5), (15, 8), (13, 10), (9, 9), (8, 7)], "bronze")
    draw_crystal(art, 11, 1, 5, 2, warm=True)
    art.line([(9, 7), (11, 7)], "gold_glint")
    art.line([(13, 7), (14, 7)], "gold_light")
    art.dots([(4, 16), (19, 15)], "crystal_light")
    return art.outlined()


def draw_werewolf():
    art = Pixels(24)
    art.poly([(9, 16), (15, 16), (18, 20), (17, 22), (13, 22),
              (12, 19), (10, 22), (5, 22), (6, 20)], "fur_shadow")
    art.poly([(8, 10), (14, 8), (18, 11), (19, 16), (16, 20),
              (11, 18), (8, 20), (5, 18), (6, 14)], "fur")
    art.poly([(8, 12), (6, 13), (4, 16), (2, 17), (4, 19), (7, 18),
              (9, 15)], "fur_light")
    art.line([(4, 17), (3, 18)], "linen")
    art.dots([(5, 18), (17, 18), (18, 17)], "linen")
    art.poly([(8, 7), (9, 3), (11, 5), (13, 5), (16, 3), (16, 8),
              (15, 10), (13, 11), (11, 13), (7, 12), (4, 10), (5, 8)], "fur_shadow")
    art.poly([(5, 9), (9, 8), (10, 6), (13, 6), (14, 8), (12, 10),
              (9, 11), (6, 11)], "fur_light")
    art.dots([(5, 9), (6, 9)], "ink")
    art.dots([(10, 8), (11, 8)], "gold_light")
    art.line([(7, 11), (10, 11)], "ink")
    art.dots([(8, 11), (11, 10)], "linen")
    art.line([(10, 14), (12, 15), (14, 14)], "red_shadow")
    return art.outlined()


def draw_mushroom():
    art = Pixels(16)
    art.poly([(6, 8), (9, 8), (9, 11), (10, 13), (6, 14), (5, 13)], "skin_shadow")
    art.line([(7, 9), (7, 12), (6, 13)], "linen")
    art.poly([(2, 8), (3, 5), (6, 3), (10, 3), (13, 6), (13, 8),
              (11, 10), (5, 10)], "red_shadow")
    art.poly([(3, 7), (5, 4), (10, 4), (12, 6), (12, 8), (5, 9)], "red")
    art.line([(4, 6), (6, 4), (8, 4)], "red_light")
    art.box((5, 6, 6, 7), "ember")
    art.box((9, 5, 10, 6), "ember")
    art.dots([(5, 6), (9, 5), (11, 7)], "gold_light")
    art.dots([(2, 11), (13, 10), (12, 12)], "violet_light")
    return art.outlined()


def draw_floor(variant):
    art = Pixels(16, "stone_shadow")
    art.poly([(0, 3), (4, 1), (8, 1), (11, 4), (9, 7), (2, 8), (0, 6)], "stone")
    art.poly([(0, 11), (3, 9), (7, 10), (10, 8), (15, 9), (15, 14), (12, 15),
              (3, 14), (0, 15)], "stone")
    art.line([(0, 9), (5, 8), (9, 9), (12, 7), (15, 7)], "stone_deep")
    art.line([(8, 0), (11, 3), (15, 3)], "stone_deep")
    art.line([(2, 4), (5, 3), (7, 3)], "stone_light")
    art.line([(7, 12), (10, 11), (12, 11)], "stone_light")
    veins = (
        ([(5, 5), (7, 6), (7, 7), (10, 8)], [(7, 6), (9, 8)]),
        ([(9, 10), (11, 12), (11, 13), (14, 14)], [(11, 12), (12, 13)]),
        ([(1, 11), (3, 11), (5, 13), (8, 13)], [(3, 11), (5, 13)]),
        ([(10, 3), (11, 5), (13, 6), (15, 6)], [(11, 5), (13, 6)]),
    )
    seam, highlights = veins[variant]
    art.line(seam, "crystal_dark")
    art.dots(highlights, "crystal")
    art.dots([(2, 13), (13, 2), (6, 9)], "stone_edge")
    return art.image


def draw_wall(top):
    art = Pixels(16, "stone_deep")
    if top:
        art.box((0, 1, 15, 13), "stone")
        art.line([(0, 1), (5, 1), (7, 2), (11, 2), (12, 1), (15, 1)], "stone_edge")
        art.line([(0, 7), (6, 7), (8, 6), (15, 6)], "stone_shadow")
        art.line([(6, 1), (6, 4), (7, 5), (7, 7)], "stone_shadow")
        art.line([(11, 7), (10, 10), (10, 13)], "stone_shadow")
        art.line([(0, 13), (4, 13), (5, 12), (10, 12), (11, 13), (15, 13)], "stone_light")
        art.dots([(4, 5), (10, 4), (12, 11)], "crystal_dark")
    else:
        art.box((0, 0, 15, 4), "stone_light")
        art.box((0, 5, 15, 10), "stone")
        art.box((0, 11, 15, 14), "stone_shadow")
        art.line([(0, 4), (3, 4), (5, 6), (8, 6), (10, 4), (15, 4)], "stone_deep")
        art.line([(3, 5), (3, 9), (2, 11), (2, 13)], "stone_deep")
        art.line([(12, 5), (12, 10), (14, 12), (14, 14)], "stone_deep")
        art.line([(6, 7), (8, 8), (8, 10), (10, 11)], "crystal_dark")
        art.dots([(8, 8), (9, 11)], "violet")
        art.dots([(1, 1), (5, 2), (13, 1), (6, 10)], "stone_edge")
    return art.image


def draw_coin():
    art = Pixels(16)
    art.poly([(5, 2), (10, 2), (13, 5), (13, 10), (10, 13), (5, 13), (2, 10),
              (2, 5)], "gold_shadow")
    art.poly([(5, 2), (9, 2), (12, 5), (12, 9), (9, 12), (5, 12), (2, 9),
              (2, 5)], "gold")
    art.line([(3, 8), (3, 5), (5, 3), (8, 3)], "gold_glint")
    art.line([(8, 5), (6, 5), (5, 7), (9, 7), (9, 9), (6, 10)], "gold_shadow")
    art.line([(7, 4), (7, 10)], "bronze")
    return art.outlined()


def draw_material():
    art = Pixels(16)
    draw_crystal(art, 4, 7, 6, 2)
    draw_crystal(art, 11, 6, 7, 2)
    draw_crystal(art, 7, 2, 11, 4)
    art.line([(8, 3), (7, 7), (7, 9)], "crystal_glow")
    return art.outlined()


def draw_card(slots):
    art = Pixels(16)
    colors = {
        3: ("green_shadow", "green_light"),
        5: ("blue_shadow", "ice_light"),
        8: ("violet_shadow", "gold_light"),
    }
    field, trim = colors[slots]
    art.poly([(4, 1), (10, 1), (12, 3), (12, 13), (11, 14), (4, 14), (3, 13),
              (3, 2)], "gold_shadow")
    art.box((4, 2, 11, 13), "linen")
    art.box((5, 3, 10, 12), field)
    art.line([(5, 4), (10, 4)], trim)
    positions = {
        3: [(6, 8), (8, 8), (10, 8)],
        5: [(6, 6), (10, 6), (8, 8), (6, 10), (10, 10)],
        8: [(6, 6), (8, 6), (10, 6), (6, 8), (10, 8), (6, 10), (8, 10), (10, 10)],
    }
    art.dots(positions[slots], "gold_glint")
    return art.outlined()


def draw_plate():
    art = Pixels(16)
    art.poly([(3, 2), (12, 2), (13, 3), (13, 12), (12, 13), (3, 13), (2, 12),
              (2, 3)], "gold_shadow")
    art.box((3, 3, 12, 11), "bronze")
    art.line([(3, 10), (3, 3), (11, 3)], "gold_light")
    art.box((5, 5, 10, 10), "leather")
    draw_crystal(art, 7, 4, 6, 2, warm=True)
    art.dots([(4, 4), (11, 4), (4, 10), (11, 10)], "gold_glint")
    return art.outlined()


def assets():
    people = (
        ("hero", ("blue_shadow", "blue", "gold")),
        ("cust_fire", ("red_shadow", "red", "ember")),
        ("cust_ice", ("ice_shadow", "ice", "ice_light")),
        ("cust_rich", ("leather", "gold_shadow", "gold_light")),
        ("cust_gag", ("violet_shadow", "violet", "gold")),
        ("cust_rookie", ("green_shadow", "green", "green_light")),
    )
    for prefix, colors in people:
        for frame in range(2):
            yield f"sprites/{prefix}_{frame}.png", draw_person(prefix, frame, colors), 48
    for frame in range(2):
        yield f"sprites/mine_golem_{frame}.png", draw_golem(frame), 48
        yield f"sprites/mine_bat_{frame}.png", draw_bat(frame), 48
    yield "sprites/mine_boss.png", draw_boss(), 96
    yield "sprites/werewolf.png", draw_werewolf(), 48
    yield "sprites/mushroom_hazard.png", draw_mushroom(), 32

    for variant in range(4):
        yield f"dungeon/mine_floor_{variant}.png", draw_floor(variant), 32
    yield "dungeon/mine_wall_top.png", draw_wall(top=True), 32
    yield "dungeon/mine_wall_face.png", draw_wall(top=False), 32

    yield "ui/icons/icon_gold.png", draw_coin(), 32
    yield "ui/icons/icon_material.png", draw_material(), 32
    for slots in (3, 5, 8):
        yield f"ui/icons/icon_card_{slots}.png", draw_card(slots), 32
    yield "ui/icons/icon_plate.png", draw_plate(), 32


def main():
    expected = {}
    for relative_path, image, size in assets():
        path = ASSET_DIR / relative_path
        path.parent.mkdir(parents=True, exist_ok=True)
        image.resize((size, size), Image.Resampling.NEAREST).save(path, format="PNG")
        expected[path] = size

    if len(expected) != 31:
        raise RuntimeError(f"Expected 31 PNG files, generated {len(expected)}")
    for path, size in expected.items():
        if not path.is_file() or path.stat().st_size == 0:
            raise RuntimeError(f"Missing or empty PNG: {path}")
        with Image.open(path) as image:
            if image.format != "PNG" or image.mode != "RGBA" or image.size != (size, size):
                raise RuntimeError(f"Incorrect PNG format or dimensions: {path}")
            image.verify()
    print("PASS: 19 sprites, 6 dungeon tiles, and 6 UI icons")


if __name__ == "__main__":
    main()
