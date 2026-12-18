"""Generate deterministic pixel UI textures for Arena Fighter."""

from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "demo/assets/ui/royal"
OUT.mkdir(parents=True, exist_ok=True)
INK = "#302016"
WOOD = "#754322"
LIGHT = "#be8250"
IRON = "#687481"
GOLD = "#f2b632"


def surface(name, size, base, light, shade, panel=False):
    rng = Random(24)
    w, h = size
    im = Image.new("RGBA", size)
    d = ImageDraw.Draw(im)
    cut = 4 if panel else 5
    outline = [
        (cut, 0),
        (w - 1 - cut, 0),
        (w - 1, cut),
        (w - 1, h - 1 - cut),
        (w - 1 - cut, h - 1),
        (cut, h - 1),
        (0, h - 1 - cut),
        (0, cut),
    ]
    d.polygon(outline, fill=INK)
    d.polygon(
        [
            (cut, 1),
            (w - 1 - cut, 1),
            (w - 2, cut),
            (w - 2, h - 1 - cut),
            (w - 1 - cut, h - 2),
            (cut, h - 2),
            (1, h - 1 - cut),
            (1, cut),
        ],
        fill=WOOD,
    )
    margin = 5 if panel else 3
    d.rectangle((margin, margin, w - 1 - margin, h - 1 - margin), fill=base)
    # Sparse stepped pigment flecks, confined to the face.
    for _ in range(w * h // 32):
        x = rng.randint(margin + 1, w - margin - 2)
        y = rng.randint(margin + 1, h - margin - 2)
        d.line(
            (x, y, min(x + rng.randint(0, 3), w - margin - 2), y),
            fill=rng.choice([light, shade, base, base]),
        )
    d.line((margin, margin - 1, w - 1 - margin, margin - 1), fill=light)
    d.line((margin, h - margin, w - 1 - margin, h - margin), fill=INK)
    d.line((cut, 1, w - 1 - cut, 1), fill=LIGHT)
    if panel:
        for x, y in [(0, 0), (w - 10, 0), (0, h - 10), (w - 10, h - 10)]:
            d.rectangle((x + 1, y + 1, x + 8, y + 8), fill=INK)
            d.rectangle((x + 2, y + 2, x + 7, y + 7), fill=IRON)
            d.line((x + 2, y + 2, x + 6, y + 2), fill="#abb1b4")
            d.rectangle((x + 4, y + 4, x + 5, y + 5), fill=GOLD)
    im.save(OUT / (name + ".png"))


surface("panel", (96, 72), "#e3b980", "#ebc994", "#d7a96e", True)
surface("button", (96, 24), "#dfb47e", "#f0ce99", "#d4a16b")
surface("hover", (96, 24), "#f0c991", "#ffe0aa", "#e0b37b")
surface("gold", (96, 24), "#e9a918", "#ffd85a", "#cf8610")
surface("pressed", (96, 24), "#a96c37", "#c58b4e", "#985c2d")
surface("danger", (96, 24), "#b73c30", "#e36645", "#952c24")
surface("slot", (24, 24), "#302522", "#42332a", "#271e1b")
surface("slot_selected", (24, 24), "#5d3b20", "#805526", "#49301b")
surface("health", (48, 12), "#c83b32", "#ef6150", "#a52b26")
surface("energy", (48, 12), "#e4a318", "#ffd14c", "#bd8011")

# Framed parchment with iron corner plates and rivets. Nine-slice margins
# keep the plates intact when the panel is resized.
rng = Random(47)
im = Image.new("RGBA", (112, 88))
d = ImageDraw.Draw(im)
d.rectangle((1, 1, 110, 86), fill=INK)
d.rectangle((2, 2, 109, 85), fill="#99592d")
for y in range(3, 85):
    if y < 8 or y > 79:
        for x in range(3, 108, 5):
            d.line(
                (x, y, min(x + rng.randint(1, 6), 108), y),
                fill=rng.choice(["#76401f", "#ae7138", "#874b24"]),
            )
d.rectangle((8, 8, 103, 79), fill="#dfb77f", outline="#66391e", width=2)
d.rectangle((10, 10, 101, 77), fill="#e6c18c", outline="#f0d09b")
for _ in range(260):
    x, y = rng.randint(12, 98), rng.randint(12, 74)
    d.line(
        (x, y, min(99, x + rng.randint(0, 2)), y),
        fill=rng.choice(["#e1b984", "#eac995", "#e6c18c"]),
    )
for x, y, sx, sy in [(0, 0, 1, 1), (111, 0, -1, 1), (0, 87, 1, -1), (111, 87, -1, -1)]:

    def corner(points):
        return [(x + a * sx, y + b * sy) for a, b in points]

    d.polygon(
        corner([(3, 0), (15, 0), (15, 5), (7, 7), (5, 15), (0, 15), (0, 3)]), fill=INK
    )
    d.polygon(
        corner([(3, 1), (14, 1), (13, 4), (6, 6), (4, 13), (1, 13), (1, 3)]), fill=IRON
    )
    d.line(corner([(3, 10), (3, 4), (6, 2), (12, 2)]), fill="#afb4b8")
    d.polygon(corner([(3, 3), (5, 3), (5, 5), (3, 5)]), fill=GOLD)
im.save(OUT / "panel.png")

# Transparent focus ring, drawn inside the control bounds.
im = Image.new("RGBA", (24, 24))
d = ImageDraw.Draw(im)
d.line(
    [(5, 0), (18, 0), (23, 5), (23, 18), (18, 23), (5, 23), (0, 18), (0, 5), (5, 0)],
    fill="#ffd655",
    width=1,
)
im.save(OUT / "focus.png")

# Shared royal standard, with the arena gate and crossed blades.
im = Image.new("RGBA", (32, 44))
d = ImageDraw.Draw(im)
d.polygon([(4, 4), (27, 4), (27, 40), (16, 34), (4, 40)], fill=INK)
d.polygon([(6, 5), (25, 5), (25, 36), (16, 31), (6, 36)], fill="#ad3028")
d.line([(7, 7), (7, 32), (16, 28), (24, 32), (24, 7)], fill=GOLD, width=1)
d.rectangle((2, 2, 29, 5), fill=WOOD)
d.line((3, 2, 28, 2), fill=GOLD)
d.polygon(
    [(10, 19), (10, 12), (13, 12), (13, 10), (18, 10), (18, 12), (21, 12), (21, 19)],
    fill=GOLD,
)
d.rectangle((14, 14, 17, 19), fill="#8c251e")
d.line((10, 22, 21, 27), fill=GOLD, width=2)
d.line((21, 22, 10, 27), fill=GOLD, width=2)
im.save(OUT / "standard.png")

# Dark oak and iron surfaces for HUD plates and title plaques.
im = Image.new("RGBA", (112, 88))
d = ImageDraw.Draw(im)
d.rectangle((1, 1, 110, 86), fill=INK)
d.rectangle((2, 2, 109, 85), fill="#824b29")
for y in range(8, 80):
    for x in range(8, 104, 9):
        shade = rng.choice(["#503225", "#583727", "#62402c", "#553426"])
        d.line((x, y, min(x + rng.randint(4, 13), 103), y), fill=shade)
for y in (22, 42, 62):
    d.line((8, y, 103, y), fill="#38251d")
    d.line((8, y + 1, 103, y + 1), fill="#765035")
for x, y, sx, sy in [(0, 0, 1, 1), (111, 0, -1, 1), (0, 87, 1, -1), (111, 87, -1, -1)]:
    points = [(0, 0), (15, 0), (15, 5), (7, 7), (5, 15), (0, 15)]
    d.polygon([(x + a * sx, y + b * sy) for a, b in points], fill=INK)
    points = [(1, 1), (14, 1), (13, 4), (6, 6), (4, 13), (1, 13)]
    d.polygon([(x + a * sx, y + b * sy) for a, b in points], fill=IRON)
    d.line(
        [
            (x + 3 * sx, y + 10 * sy),
            (x + 3 * sx, y + 3 * sy),
            (x + 12 * sx, y + 2 * sy),
        ],
        fill="#b7b9b8",
    )
    d.point((x + 4 * sx, y + 4 * sy), fill=GOLD)
im.save(OUT / "oak_frame.png")

# Team banners share the same royal emblem.
standard = Image.open(OUT / "standard.png").convert("RGBA")
blue = standard.copy()
pixels = blue.load()
for y in range(blue.height):
    for x in range(blue.width):
        r, g, b, a = pixels[x, y]
        if r == 173 and g == 48 and b == 40:
            pixels[x, y] = (32, 91, 160, a)
        elif r == 140 and g == 37 and b == 30:
            pixels[x, y] = (25, 61, 112, a)
blue.save(OUT / "standard_blue.png")

# Reusable clipped-corner button faces with metallic rivets.
for name, base, light, shade in [
    ("action", "#e6a711", "#ffcf43", "#c98109"),
    ("secondary", "#d6a76f", "#edc58c", "#bd8751"),
    ("danger", "#ad332c", "#e05a42", "#852820"),
]:
    surface(name, (96, 24), base, light, shade)
    im = Image.open(OUT / (name + ".png")).convert("RGBA")
    d = ImageDraw.Draw(im)
    for x in (5, 90):
        d.rectangle((x, 10, x + 1, 13), fill=INK)
        d.point((x, 10), fill=GOLD)
    im.save(OUT / (name + ".png"))

# Compact HUD plate with dark inset, broad metal brackets and brass studs.
im = Image.new("RGBA", (128, 64))
d = ImageDraw.Draw(im)
d.rectangle((1, 1, 126, 62), fill="#302016")
d.rectangle((2, 2, 125, 61), fill="#89502b")
d.rectangle((5, 5, 122, 58), fill="#442b20")
d.rectangle((7, 7, 120, 56), fill="#493127")
for _ in range(210):
    x, y = rng.randint(8, 117), rng.randint(8, 55)
    d.line(
        (x, y, min(x + rng.randint(1, 5), 119), y),
        fill=rng.choice(["#53392a", "#402b23", "#59402c"]),
    )
for x, y, sx, sy in [(0, 0, 1, 1), (127, 0, -1, 1), (0, 63, 1, -1), (127, 63, -1, -1)]:

    def pts(points):
        return [(x + a * sx, y + b * sy) for a, b in points]

    d.polygon(pts([(1, 1), (13, 1), (13, 5), (6, 7), (5, 13), (1, 13)]), fill="#302016")
    d.polygon(pts([(2, 2), (12, 2), (11, 4), (5, 6), (4, 12), (2, 11)]), fill="#747d85")
    d.line(pts([(3, 9), (3, 3), (10, 3)]), fill="#bfc2bf")
    d.polygon(pts([(4, 4), (6, 4), (6, 6), (4, 6)]), fill="#e8ac39")
im.save(OUT / "hud_plate.png")

# Header plaque and ornamental title ribbon.
surface("plaque", (96, 24), "#493127", "#63432e", "#39251c")
surface("ribbon", (96, 24), "#a72c25", "#d34934", "#80221c")
