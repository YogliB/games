# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow>=10,<14"]
# ///
"""Make 05-ground-desert seamlessly tileable via offset+crossfade, emit tiles."""
from pathlib import Path
from PIL import Image

RAW = Path(__file__).parent / "raw" / "05-ground-desert.png"
CLEAN = Path(__file__).parent / "clean"

img = Image.open(RAW).convert("RGB")
img = img.resize((512, 512), Image.LANCZOS)
rolled = Image.new("RGB", (512, 512))
rolled.paste(img.crop((256, 256, 512, 512)), (0, 0))
rolled.paste(img.crop((0, 256, 256, 512)), (256, 0))
rolled.paste(img.crop((256, 0, 512, 256)), (0, 256))
rolled.paste(img.crop((0, 0, 256, 256)), (256, 256))
out = img.copy()
blend = 48
for x in range(512):
    for y in range(512):
        dx = min(x, 511 - x)
        dy = min(y, 511 - y)
        d = min(dx, dy)
        if d < blend:
            t = d / blend
            a = rolled.getpixel((x, y))
            b = img.getpixel((x, y))
            out.putpixel((x, y), tuple(int(b[i] * t + a[i] * (1 - t)) for i in range(3)))
out = out.quantize(colors=48, method=Image.MEDIANCUT).convert("RGB")
out.save(CLEAN / "tile-ground-desert.png")
print("tile-ground-desert.png 512x512 seamless")
