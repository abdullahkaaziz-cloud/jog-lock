"""Frame the simulator screenshots for the App Store (6.9-inch, 1320 x 2868).

Each raw screenshot from the Screenshots workflow is shrunk onto warm paper
with a caption above it in the app's display font, in the Race Day look.

    python3 Tools/frame_screenshots.py RAW_DIR OUT_DIR
"""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

W, H = 1320, 2868
PAPER = (0xF3, 0xEF, 0xE6)
INK = (0x17, 0x14, 0x0F)
RED = (0xC8, 0x32, 0x1A)
FONTS = Path(__file__).resolve().parent.parent / "JogLockTracker" / "Fonts"

# Raw file stem (without its number) -> (kicker, headline lines).
CAPTIONS = {
    "locked": ("RUN FIRST", ["Your apps open", "when you've run."]),
    "unlocked": ("THEN SCROLL", ["Today's run done.", "Apps open till 4 am."]),
    "runs": ("HONEST KM", ["Every metre checked", "against your steps."]),
    "lock": ("YOUR RULES", ["Pick what stays", "locked, and how far."]),
    "onboarding": ("JOG FOR IT", ["A running app", "with a deal."]),
}
ORDER = ["locked", "unlocked", "runs", "lock", "onboarding"]


def rounded(img: Image.Image, radius: int) -> Image.Image:
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, *img.size), radius=radius, fill=255)
    out = Image.new("RGBA", img.size)
    out.paste(img, (0, 0), mask)
    return out


def frame(raw: Path, kicker: str, lines: list[str]) -> Image.Image:
    canvas = Image.new("RGB", (W, H), PAPER)
    draw = ImageDraw.Draw(canvas)
    heading = ImageFont.truetype(str(FONTS / "ArchivoTrack-Heading.ttf"), 44)
    # The biggest size at which every line fits with a margin.
    size = 104
    while size > 60:
        display = ImageFont.truetype(str(FONTS / "ArchivoTrack-Display.ttf"), size)
        if all(draw.textlength(line, font=display) <= W - 140 for line in lines):
            break
        size -= 4

    y = 150
    draw.text((W // 2, y), kicker, font=heading, fill=RED, anchor="mt")
    y += 90
    for line in lines:
        draw.text((W // 2, y), line, font=display, fill=INK, anchor="mt")
        y += round(size * 1.17)

    shot = Image.open(raw).convert("RGB")
    top = y + 70
    scale = (H - top - 40) / shot.height
    shot = shot.resize((round(shot.width * scale), round(shot.height * scale)), Image.LANCZOS)
    x = (W - shot.width) // 2
    border = 14
    draw.rounded_rectangle(
        (x - border, top - border, x + shot.width + border, top + shot.height + border), radius=110, fill=INK
    )
    canvas.paste(rounded(shot, 96), (x, top), rounded(shot, 96))
    return canvas


def main() -> None:
    raw_dir, out_dir = Path(sys.argv[1]), Path(sys.argv[2])
    out_dir.mkdir(parents=True, exist_ok=True)
    raws = {p.stem.split("-", 1)[1]: p for p in raw_dir.glob("*.png")}
    for i, look in enumerate(ORDER, start=1):
        if look not in raws:
            print(f"missing {look}")
            continue
        kicker, lines = CAPTIONS[look]
        image = frame(raws[look], kicker, lines)
        path = out_dir / f"{i}-{look}.png"
        image.save(path)
        print(path, image.size)


if __name__ == "__main__":
    main()
