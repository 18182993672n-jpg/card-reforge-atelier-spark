"""Draw the Stage 3 pixel sprites and inventory icons at native 2× scale."""

from pathlib import Path

from PIL import Image, ImageDraw


ASSETS = Path(__file__).resolve().parent.parent / "game" / "assets"
INK = "#281a20"
GOLD_DARK = "#815030"
GOLD = "#d79a49"
GOLD_LIGHT = "#f9ce75"
GOLD_GLINT = "#fff1ba"


def pixel_canvas(width: int, height: int) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    image = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    return image, ImageDraw.Draw(image)


def shadow_oval() -> Image.Image:
    image, draw = pixel_canvas(16, 8)
    # Concentric pixel bands give the contact shadow a soft stepped edge.
    draw.line((5, 0, 10, 0), fill=(29, 16, 15, 22))
    draw.line((5, 7, 10, 7), fill=(29, 16, 15, 22))
    draw.rectangle((3, 1, 12, 6), fill=(29, 16, 15, 30))
    draw.rectangle((1, 2, 14, 5), fill=(29, 16, 15, 38))
    draw.rectangle((0, 3, 15, 4), fill=(29, 16, 15, 41))
    draw.rectangle((3, 2, 12, 5), fill=(27, 15, 14, 74))
    draw.rectangle((2, 3, 13, 4), fill=(27, 15, 14, 84))
    draw.rectangle((5, 3, 10, 4), fill=(23, 13, 12, 115))
    return image


def ally_slime() -> Image.Image:
    image, draw = pixel_canvas(24, 24)
    draw.polygon(
        [(8, 0), (15, 0), (17, 1), (19, 2), (19, 4), (17, 5),
         (15, 6), (8, 6), (6, 5), (4, 4), (4, 2), (6, 1)],
        fill=INK,
    )
    draw.polygon(
        [(8, 1), (15, 1), (18, 2), (18, 4), (15, 5),
         (8, 5), (5, 4), (5, 2)],
        fill=GOLD,
    )
    draw.line((8, 2, 15, 2), fill=GOLD_GLINT)
    draw.line((8, 3, 15, 3), fill=(0, 0, 0, 0))
    draw.line((7, 4, 16, 4), fill=GOLD_LIGHT)
    draw.point((6, 2), fill=GOLD_LIGHT)

    draw.polygon(
        [(10, 7), (14, 7), (16, 8), (18, 10), (20, 11), (20, 13),
         (22, 15), (22, 19), (21, 21), (19, 22), (4, 22), (2, 21),
         (1, 19), (1, 16), (3, 13), (4, 11), (7, 10), (8, 8)],
        fill=INK,
    )
    draw.polygon(
        [(10, 8), (14, 8), (16, 9), (18, 11), (19, 12), (21, 16),
         (21, 19), (19, 21), (4, 21), (2, 19), (2, 16), (5, 12), (8, 11)],
        fill="#25664e",
    )
    draw.polygon(
        [(10, 9), (14, 9), (17, 11), (19, 14), (20, 16), (19, 19),
         (17, 20), (5, 20), (3, 18), (3, 16), (5, 13), (8, 12)],
        fill="#49a260",
    )
    draw.polygon(
        [(10, 9), (13, 9), (16, 11), (17, 12), (13, 12),
         (11, 13), (6, 13), (7, 12), (9, 11)],
        fill="#8ace74",
    )
    draw.line((10, 10, 12, 10), fill="#e2f7a9")
    draw.point((8, 11), fill="#c4ed91")

    for x in (6, 14):
        draw.polygon(
            [(x + 1, 13), (x + 2, 13), (x + 3, 14), (x + 3, 17),
             (x + 2, 18), (x + 1, 18), (x, 17), (x, 14)],
            fill=INK,
        )
        draw.rectangle((x + 1, 14, x + 2, 15), fill="#fffae0")
        draw.point((x + 2, 17), fill="#65b88b")
    draw.line((4, 18, 5, 18), fill="#e4ab79")
    draw.line((18, 18, 19, 18), fill="#e4ab79")
    draw.line([(10, 17), (11, 18), (12, 18), (13, 17)], fill=INK)
    return image


def proj_qigong() -> Image.Image:
    image, draw = pixel_canvas(12, 12)
    draw.polygon(
        [(2, 0), (5, 0), (7, 1), (9, 3), (10, 5), (10, 6), (9, 8),
         (7, 10), (5, 11), (2, 11), (4, 9), (5, 7), (6, 6), (6, 5),
         (5, 4), (4, 2)],
        fill=INK,
    )
    draw.polygon(
        [(4, 1), (6, 1), (8, 3), (9, 5), (9, 6), (8, 8), (6, 10),
         (4, 10), (6, 8), (7, 6), (7, 5), (6, 3)],
        fill="#edab4d",
    )
    draw.line(
        [(5, 1), (7, 3), (8, 5), (8, 6), (7, 8), (5, 10)],
        fill="#82dfc9",
    )
    draw.line((8, 4, 8, 7), fill="#e7ffdf")
    draw.point((7, 3), fill="#e7ffdf")
    draw.point((7, 8), fill="#e7ffdf")
    draw.point((2, 4), fill="#b47541")
    draw.point((1, 7), fill=GOLD_LIGHT)
    return image


def proj_magnet() -> Image.Image:
    image, draw = pixel_canvas(8, 8)
    palette = {
        "#": INK,
        "S": "#f1e4cf",
        "s": "#a39caa",
        "R": "#ed6460",
        "r": "#a3323e",
        "B": "#64b1db",
        "b": "#345b97",
    }
    pixels = (
        "###..###",
        "#S#..#S#",
        "#s#..#s#",
        "#R#..#B#",
        "#R####B#",
        "#RRrbBB#",
        ".#rrbb#.",
        "..####..",
    )
    for y, row in enumerate(pixels):
        for x, pixel in enumerate(row):
            if pixel != ".":
                draw.point((x, y), fill=palette[pixel])
    return image


def melon_slice() -> Image.Image:
    image, draw = pixel_canvas(12, 12)
    draw.polygon(
        [(5, 1), (6, 1), (8, 4), (10, 7), (10, 9), (8, 10),
         (3, 11), (1, 10), (0, 9), (0, 8), (2, 5)],
        fill=INK,
    )
    draw.polygon([(5, 2), (9, 8), (8, 9), (3, 10), (1, 9), (1, 8)],
                 fill="#2c7445")
    draw.line([(1, 8), (3, 9), (6, 9), (8, 8)], fill="#a4ca69")
    draw.polygon([(5, 2), (8, 7), (6, 8), (3, 8), (2, 7)], fill="#c13845")
    draw.polygon([(5, 3), (7, 6), (6, 7), (3, 7), (4, 5)], fill="#f35e58")
    draw.point((5, 3), fill="#ff9a79")
    draw.point((4, 5), fill=INK)
    draw.point((3, 7), fill=INK)
    draw.point((6, 7), fill=INK)

    draw.polygon(
        [(10, 0), (11, 0), (11, 3), (9, 6), (8, 6),
         (7, 9), (5, 10), (4, 9), (5, 7), (7, 4)],
        fill=INK,
    )
    draw.polygon([(10, 1), (10, 3), (8, 5), (7, 5), (8, 3)],
                 fill="#aeb8bc")
    draw.line([(10, 1), (9, 3), (8, 4)], fill="#f8f3d9")
    draw.line((7, 6, 5, 9), fill="#896045")
    draw.point((7, 6), fill=GOLD_LIGHT)
    return image


def icon_book() -> Image.Image:
    image, draw = pixel_canvas(16, 16)
    draw.polygon(
        [(3, 0), (12, 0), (14, 2), (14, 13), (12, 15), (2, 15),
         (1, 14), (1, 3)],
        fill=INK,
    )
    draw.polygon([(3, 2), (13, 2), (13, 13), (12, 14), (2, 14), (2, 4)],
                 fill="#5d2731")
    draw.rectangle((4, 1, 12, 11), fill="#7f3336")
    draw.rectangle((5, 2, 11, 3), fill="#a34742")
    draw.line((3, 3, 3, 12), fill="#431f27")
    draw.line((4, 3, 4, 11), fill="#b25745")
    draw.line((4, 12, 12, 12), fill="#f0cf8e")
    draw.line((3, 13, 12, 13), fill="#9f724a")
    draw.line((3, 14, 11, 14), fill="#532b29")

    draw.line([(4, 2), (4, 1), (6, 1)], fill=GOLD_LIGHT)
    draw.line([(10, 1), (12, 1), (13, 2), (13, 3)], fill=GOLD_LIGHT)
    draw.line([(13, 9), (13, 11), (11, 11)], fill=GOLD)
    draw.line([(4, 9), (4, 11), (6, 11)], fill=GOLD)
    draw.polygon([(8, 4), (10, 6), (8, 8), (6, 6)], fill=INK)
    draw.polygon([(8, 5), (9, 6), (8, 7), (7, 6)], fill=GOLD_LIGHT)
    draw.point((8, 5), fill=GOLD_GLINT)
    return image


def icon_ledger() -> Image.Image:
    image, draw = pixel_canvas(16, 16)
    draw.polygon(
        [(3, 2), (11, 2), (13, 4), (13, 13), (11, 15), (2, 15),
         (1, 14), (1, 4)],
        fill=INK,
    )
    draw.polygon([(3, 3), (11, 3), (12, 5), (12, 13), (11, 14),
                  (2, 14), (2, 4)], fill="#7c4937")
    draw.polygon([(4, 3), (10, 3), (11, 4), (11, 12), (4, 12), (3, 13),
                  (3, 4)], fill="#c49359")
    draw.rectangle((4, 4, 10, 11), fill="#edc488")
    draw.line((4, 4, 9, 4), fill="#fff0bc")
    draw.line((5, 6, 8, 6), fill="#9e6749")
    draw.line((5, 8, 9, 8), fill="#9e6749")
    draw.line((5, 10, 7, 10), fill="#9e6749")
    draw.line((3, 13, 10, 13), fill="#dfa467")

    draw.polygon(
        [(13, 0), (15, 0), (15, 4), (13, 7), (11, 9), (10, 9),
         (8, 12), (7, 12), (7, 10), (9, 7), (9, 5), (11, 2)],
        fill=INK,
    )
    draw.polygon([(13, 1), (14, 1), (14, 4), (12, 7), (10, 8),
                  (10, 5), (11, 3)], fill=GOLD)
    draw.line([(13, 2), (12, 3), (12, 4), (10, 7), (8, 11)], fill=GOLD_LIGHT)
    draw.point((13, 1), fill=GOLD_GLINT)
    draw.point((13, 4), fill=GOLD_DARK)
    return image


def icon_crown() -> Image.Image:
    image, draw = pixel_canvas(16, 16)
    draw.polygon(
        [(0, 3), (2, 3), (4, 6), (6, 4), (7, 1), (8, 1), (9, 4),
         (11, 6), (13, 3), (15, 3), (15, 6), (13, 10), (13, 13),
         (12, 14), (3, 14), (2, 13), (2, 10), (0, 6)],
        fill=INK,
    )
    draw.polygon(
        [(1, 4), (2, 4), (4, 7), (6, 6), (7, 3), (8, 3), (9, 6),
         (11, 7), (13, 4), (14, 4), (14, 6), (12, 10), (12, 13),
         (3, 13), (3, 10), (1, 6)],
        fill=GOLD,
    )
    draw.line([(1, 4), (4, 8), (6, 7), (7, 4)], fill=GOLD_LIGHT)
    draw.line([(8, 4), (9, 7), (11, 8), (14, 4)], fill=GOLD_LIGHT)
    draw.line((3, 10, 12, 10), fill=GOLD_DARK)
    draw.line((3, 11, 12, 11), fill=GOLD_LIGHT)
    draw.line((4, 13, 11, 13), fill=GOLD_DARK)
    draw.polygon([(7, 6), (8, 6), (10, 8), (10, 9), (8, 11),
                  (7, 11), (5, 9), (5, 8)], fill="#672636")
    draw.polygon([(7, 7), (8, 7), (9, 8), (9, 9), (8, 10),
                  (7, 10), (6, 9), (6, 8)], fill="#d7484c")
    draw.line((7, 7, 8, 7), fill="#ff987c")
    draw.point((7, 8), fill="#ffbe9c")
    draw.point((4, 11), fill=GOLD_GLINT)
    draw.point((11, 11), fill=GOLD_GLINT)
    return image


def main() -> None:
    sprites = ASSETS / "sprites"
    icons = ASSETS / "ui" / "icons"
    outputs = (
        (sprites / "shadow_oval.png", (32, 16), shadow_oval),
        (sprites / "ally_slime.png", (48, 48), ally_slime),
        (sprites / "proj_qigong.png", (24, 24), proj_qigong),
        (sprites / "proj_magnet.png", (16, 16), proj_magnet),
        (sprites / "melon_slice.png", (24, 24), melon_slice),
        (icons / "icon_book.png", (32, 32), icon_book),
        (icons / "icon_ledger.png", (32, 32), icon_ledger),
        (icons / "icon_crown.png", (32, 32), icon_crown),
    )

    for path, size, draw_sprite in outputs:
        with draw_sprite() as native:
            if (native.width * 2, native.height * 2) != size:
                raise ValueError(f"{path.name}: unexpected native canvas size {native.size}")
            path.parent.mkdir(parents=True, exist_ok=True)
            with native.resize(size, Image.Resampling.NEAREST) as image:
                image.save(path, format="PNG", optimize=True)

    for path, size, _ in outputs:
        if not path.is_file():
            raise FileNotFoundError(path)
        with Image.open(path) as image:
            if image.format != "PNG" or image.mode != "RGBA" or image.size != size:
                raise ValueError(f"{path.name}: expected an RGBA PNG at {size}")
            image.verify()

    print("PASS: Stage 3 assets generated (8 files)")


if __name__ == "__main__":
    main()
