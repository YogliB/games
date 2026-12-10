# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow>=10,<14"]
# ///
"""Paper-craft asset generator for There Comes a Time. Deterministic seeds."""
import json
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).parent / "output"
OUT.mkdir(exist_ok=True)

CREAM = (234, 220, 196, 255)
CREAM_DARK = (208, 185, 154, 255)
NAVY = (38, 55, 73, 255)
INK = (13, 18, 24)
DESERT_BASE = (201, 121, 87)
WINTER_BASE = (220, 238, 242)


def paper_grain(size, base_rgb, seed, fiber_alpha=14, blur=0.6):
    rng = random.Random(seed)
    img = Image.new("RGBA", size, base_rgb + (255,) if len(base_rgb) == 3 else base_rgb)
    noise = Image.new("L", size, 0)
    px = noise.load()
    for y in range(size[1]):
        for x in range(size[0]):
            px[x, y] = rng.randint(0, 255)
    noise = noise.filter(ImageFilter.GaussianBlur(blur))
    grain = Image.merge("RGBA", (noise, noise, noise, noise.point(lambda v: fiber_alpha)))
    img = Image.alpha_composite(img, grain)
    fibers = ImageDraw.Draw(img)
    for _ in range(int(size[0] * size[1] / 900)):
        x, y = rng.uniform(0, size[0]), rng.uniform(0, size[1])
        ln = rng.uniform(3, 9)
        ang = rng.uniform(0, 3.14)
        import math
        fibers.line(
            [(x, y), (x + math.cos(ang) * ln, y + math.sin(ang) * ln * 0.4)],
            fill=(255, 255, 255, rng.randint(8, 20)), width=1)
    return img


def deckle_mask(size, polygon, seed, roughness=5):
    rng = random.Random(seed)
    mask = Image.new("L", size, 0)
    pts = []
    for i in range(len(polygon)):
        x0, y0 = polygon[i]
        x1, y1 = polygon[(i + 1) % len(polygon)]
        steps = max(2, int(((x1 - x0) ** 2 + (y1 - y0) ** 2) ** 0.5 / 6))
        for s in range(steps):
            t = s / steps
            pts.append((x0 + (x1 - x0) * t + rng.uniform(-roughness, roughness),
                        y0 + (y1 - y0) * t + rng.uniform(-roughness, roughness)))
    ImageDraw.Draw(mask).polygon(pts, fill=255)
    return mask.filter(ImageFilter.GaussianBlur(0.8))


def bake(img, name):
    img.save(OUT / name)
    print("wrote", name)


def ruin_card(width, height, name, face, shade, seed, arch=True):
    pad = 30
    size = (width + pad * 2, height + pad * 2)
    body = paper_grain(size, face, seed)
    poly = [(pad, pad + height), (pad, pad + 14), (pad + width * 0.25, pad + 2),
            (pad + width * 0.5, pad + 16), (pad + width * 0.75, pad + 4),
            (pad + width, pad + 12), (pad + width, pad + height)]
    mask = deckle_mask(size, poly, seed + 1)
    card = Image.new("RGBA", size, (0, 0, 0, 0))
    card.paste(body, (0, 0), mask)
    d = ImageDraw.Draw(card)
    facet = [(pad + width * 0.66, pad + height), (pad + width * 0.66, pad + 8),
             (pad + width, pad + 12), (pad + width, pad + height)]
    d.polygon(facet, fill=shade[:3] + (170,))
    if arch:
        ax = pad + width * 0.5
        d.polygon([(ax - 11, pad + height), (ax - 11, pad + height - 20),
                   (ax, pad + height - 34), (ax + 11, pad + height - 20),
                   (ax + 11, pad + height)], fill=shade[:3] + (255,))
    shadow = Image.new("RGBA", (size[0] + 24, size[1] + 24), (0, 0, 0, 0))
    sm = deckle_mask(size, poly, seed + 1)
    sil = Image.new("RGBA", size, INK + (120,))
    shadow.paste(sil, (14, 16), sm)
    shadow = shadow.filter(ImageFilter.GaussianBlur(2))
    final = Image.new("RGBA", shadow.size, (0, 0, 0, 0))
    final.alpha_composite(shadow)
    final.alpha_composite(card, (6, 2))
    bake(final, name)


def ground_tile(name, base, band, seed):
    size = (256, 1024)
    img = paper_grain(size, base, seed, fiber_alpha=10)
    overlay = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    rng = random.Random(seed + 5)
    edges = []
    y = -10
    while y < size[1] + 40:
        edges.append([(x, y + rng.uniform(-8, 8)) for x in range(0, 257, 32)])
        y += rng.uniform(80, 160)
    for i in range(len(edges) - 1):
        if i % 2 == 0:
            d.polygon(edges[i] + edges[i + 1][::-1], fill=band + (85,))
        img = Image.alpha_composite(img, overlay)
    img = img.filter(ImageFilter.GaussianBlur(1.5))
    bake(img, name)


def traveler(name):
    size = (96, 128)
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = 44
    d.ellipse([cx - 22, 112, cx + 22, 124], fill=INK + (80,))
    rng = random.Random(55)

    def cutout(poly, rgb, seed):
        piece = paper_grain(size, rgb, seed)
        m = deckle_mask(size, poly, seed + 1, roughness=1.6)
        img.paste(piece, (0, 0), m)

    cutout([(cx - 2, 66), (cx + 8, 66), (cx + 12, 108), (cx + 4, 108)], NAVY, 56)
    cutout([(cx - 10, 66), (cx - 2, 66), (cx - 6, 104), (cx - 13, 104)], NAVY, 57)
    cutout([(cx - 16, 64), (cx + 12, 64), (cx + 9, 40), (cx - 13, 40)], NAVY, 58)
    cutout([(cx - 13, 40), (cx + 9, 40), (cx + 4, 30), (cx - 8, 30)], NAVY, 59)
    head_poly = []
    import math
    for i in range(14):
        a = 6.2832 * i / 14
        head_poly.append((cx - 2 + math.cos(a) * 11, 22 + math.sin(a) * 11))
    cutout(head_poly, CREAM, 60)
    scarf_poly = [(cx - 12, 32), (cx + 6, 34), (cx + 30, 44), (cx + 44, 42),
                  (cx + 38, 50), (cx + 22, 48), (cx - 10, 42)]
    cutout(scarf_poly, (217, 39, 25), 61)
    bake(img, name)


def tear_rim(name):
    size = (220, 260)
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    rng = random.Random(99)
    cx, cy = 110, 130
    pts = []
    for i in range(28):
        import math
        a = math.tau if False else 6.2832 * i / 28
        r = 78 + rng.uniform(-16, 16) + math.sin(a * 2) * 6
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r * 1.3))
    rim = paper_grain(size, (247, 233, 201), 98)
    outer = deckle_mask(size, pts, 97, roughness=3)
    inner_pts = [(cx + (px - cx) * 0.78, cy + (py - cy) * 0.78) for px, py in pts]
    inner = Image.new("L", size, 0)
    ImageDraw.Draw(inner).polygon(inner_pts, fill=255)
    inner = inner.filter(ImageFilter.GaussianBlur(0.8))
    from PIL import ImageChops
    ring = ImageChops.subtract(outer, inner)
    hole = Image.new("RGBA", size, (0, 0, 0, 0))
    hole.paste(rim, (0, 0), ring)
    bake(hole, name)


def main():
    ruin_card(180, 90, "ruin-desert-a.png", CREAM, CREAM_DARK, 11)
    ruin_card(180, 90, "ruin-winter-a.png", (220, 232, 234), (168, 188, 196), 12)
    ruin_card(120, 70, "ruin-desert-b.png", CREAM, CREAM_DARK, 13, arch=False)
    ruin_card(120, 70, "ruin-winter-b.png", (220, 232, 234), (168, 188, 196), 14, arch=False)
    ground_tile("ground-desert.png", DESERT_BASE, (168, 88, 62), 21)
    ground_tile("ground-winter.png", WINTER_BASE, (140, 190, 205), 22)
    traveler("traveler.png")
    tear_rim("tear-rim.png")
    manifest = {
        "assets": [
            {"file": n, "source": {"kind": "procedural", "tool": "assets/paper-craft/generate.py"},
             "license": "original — project-owned", "technical_checks_passed": False}
            for n in ["ruin-desert-a.png", "ruin-winter-a.png", "ruin-desert-b.png",
                      "ruin-winter-b.png", "ground-desert.png", "ground-winter.png",
                      "traveler.png", "tear-rim.png"]
        ]
    }
    (OUT / "asset-manifest.json").write_text(json.dumps(manifest, indent=2))
    print("manifest written")


if __name__ == "__main__":
    sys.exit(main())
