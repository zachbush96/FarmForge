"""CC0-1.0. Make the review sheet from the eight Cycles renders with Pillow."""

import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

KIT = Path(__file__).resolve().parents[1]
ROOT = KIT.parents[1]
data = json.loads((KIT / "manifest.json").read_text())
spruce, cream, honey = "#133F3B", "#FFF6DC", "#FFBE52"
paper = Image.new("RGB", (2048, 1500), "#F4EAD2")
pen = ImageDraw.Draw(paper)


def label(x, y, s, size, color, bold=False, align="lm"):
    for face in (
        ("segoeuib.ttf", "DejaVuSans-Bold.ttf", "Arial Bold.ttf")
        if bold
        else ("segoeui.ttf", "DejaVuSans.ttf", "Arial.ttf")
    ):
        try:
            font = ImageFont.truetype(face, size)
            break
        except OSError:
            font = ImageFont.load_default(size)
    pen.text((x, y), s, font=font, anchor=align, fill=color)


pen.rectangle((0, 0, paper.width, 174), spruce)
pen.line((0, 174, paper.width, 174), honey, 8)
# A grain sprig echoes the relief cast into the silo.
pen.line((94, 53, 94, 139), honey, 7)
for i in range(3):
    y = 125 - 26 * i
    for s in (-1, 1):
        pen.polygon([(94, y), (94 + s * 28, y - 13), (94 + s * 32, y - 31), (94 + s * 6, y - 19)], honey)
pen.polygon([(94, 27), (104, 44), (94, 66), (84, 44)], honey)
label(172, 51, "C I D E R   H O L L O W     /     F F – 0 2 5", 23, honey, True)
label(168, 108, "Valley kit", 66, cream, True)
label(1984, 68, "FarmForge    /    08 models", 32, cream, True, "rm")
label(1984, 116, "Width × height × depth in metres     •     CC0-1.0", 25, cream, False, "rm")
for i, asset in enumerate(data["assets"]):
    x, y = 46 + (i % 4) * 496, 218 + (i // 4) * 642
    preview = Image.open(ROOT / asset["preview_path"]).convert("RGB")
    tile = preview.resize((468, 468), Image.Resampling.LANCZOS)
    pen.rounded_rectangle((x, y, x + 468, y + 602), radius=24, fill="#FFFCF1")
    mask = Image.new("L", tile.size)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, 467, 510), radius=24, fill=255)
    paper.paste(tile, (x, y), mask)
    label(x + 24, y + 512, asset["id"][7:].replace("_", " ").capitalize(), 35, spruce, True)
    label(x + 24, y + 562, " × ".join(f"{v:.2f}" for v in asset["dimensions_m"]), 23, "#37625F")
    label(x + 443, y + 562, f"{asset['triangle_count']:,} tris", 22, "#A64C25", True, "rm")
paper.save(ROOT / data["overview"], optimize=True)
