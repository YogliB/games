# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow>=10,<14"]
# ///
"""Split 04-props.png into individual prop sprites via column-gap segmentation."""
from pathlib import Path
from PIL import Image
import sys
sys.path.insert(0, str(Path(__file__).parent))
from normalize import chroma_key, quantize

NAMES = ["prop-crate", "prop-lantern", "prop-signpost", "prop-bedroll", "prop-jug"]
RAW = Path(__file__).parent / "raw" / "04-props.png"
CLEAN = Path(__file__).parent / "clean"

img = chroma_key(Image.open(RAW))
alpha = img.split()[3]
w, h = img.size
cols = [any(alpha.getpixel((x, y)) > 8 for y in range(0, h, 2)) for x in range(w)]
runs = []
start = None
for x, filled in enumerate(cols):
    if filled and start is None:
        start = x
    elif not filled and start is not None:
        if x - start > 10:
            runs.append((start, x))
        start = None
if start is not None:
    runs.append((start, w))
print(f"found {len(runs)} objects")
for i, (x0, x1) in enumerate(runs[: len(NAMES)]):
    piece = img.crop((x0, 0, x1, h))
    bbox = piece.split()[3].getbbox()
    if bbox:
        piece = piece.crop(bbox)
    piece = quantize(piece, 32)
    piece.save(CLEAN / f"{NAMES[i]}.png")
    print(f"{NAMES[i]}.png {piece.size}")
