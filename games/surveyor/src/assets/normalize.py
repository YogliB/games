# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow>=10,<14"]
# ///
"""Normalize AI-generated pixel art for engine use.

Reads raw/*.png, writes clean/<name>.png. Per-asset config below:
mode sprite  -> chroma-key magenta to alpha, despill edges, snap to grid
mode scene   -> resize + palette quantize, no alpha (concept frames)
"""
import sys
from pathlib import Path

from PIL import Image

RAW = Path(__file__).parent / "raw"
CLEAN = Path(__file__).parent / "clean"
CLEAN.mkdir(exist_ok=True)

ASSETS = {
    "01-hub-concept.png": {"mode": "scene", "size": (640, 360), "colors": 48},
    "02-surveyor.png": {"mode": "sprite", "size": (32, 48), "colors": 16},
    "03-crossing-door.png": {"mode": "sprite", "size": (64, 96), "colors": 24},
    "04-props.png": {"mode": "sprite", "size": None, "colors": 32},
}

MAGENTA = (255, 0, 255)
KEY_TOLERANCE = 90


def chroma_key(img):
    img = img.convert("RGBA")
    px = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            dist = abs(r - MAGENTA[0]) + abs(g - MAGENTA[1]) + abs(b - MAGENTA[2])
            if dist < KEY_TOLERANCE:
                px[x, y] = (0, 0, 0, 0)
            elif dist < KEY_TOLERANCE * 2 and b > r and b > g:
                spill = min(255, b - max(r, g))
                px[x, y] = (r, g, max(0, b - spill), a)
    return img


def snap_to_grid(img, size):
    if size is None:
        return img
    return img.resize(size, Image.NEAREST)


def quantize(img, colors):
    has_alpha = img.mode == "RGBA"
    alpha = img.split()[3] if has_alpha else None
    rgb = img.convert("RGB").quantize(colors=colors, method=Image.MEDIANCUT)
    out = rgb.convert("RGBA")
    if alpha is not None:
        out.putalpha(alpha)
    return out


def process(name, cfg):
    src = RAW / name
    if not src.exists():
        print(f"skip {name} (not in raw/)")
        return False
    img = Image.open(src)
    if cfg["mode"] == "sprite":
        img = chroma_key(img)
    img = snap_to_grid(img, cfg["size"])
    img = quantize(img, cfg["colors"])
    out = CLEAN / name.replace("raw/", "")
    img.save(out)
    print(f"clean/{out.name} {img.size} {len(img.getcolors(maxcolors=256) or [])} colors")
    return True


def main():
    done = 0
    for name, cfg in ASSETS.items():
        done += process(name, cfg)
    for extra in RAW.glob("*.png"):
        if extra.name not in ASSETS:
            print(f"note: {extra.name} has no config in ASSETS — skipped")
    print(f"{done}/{len(ASSETS)} assets normalized")
    return 0


if __name__ == "__main__":
    sys.exit(main())
