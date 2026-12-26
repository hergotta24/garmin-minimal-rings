#!/usr/bin/env python3
"""Render the bundled DejaVu Sans Mono Bold into the bitmap fonts the watch face uses.

Only needed when a size or character set changes: pip install pillow, then run this file.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "tools/fonts/DejaVuSansMono-Bold.ttf"
OUT = ROOT / "resources/fonts"
CAPS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
DIGITS = "0123456789"
FONTS = {
    "time": (76, DIGITS + ":"),
    "large": (32, DIGITS + "-"),
    "text": (20, " " + DIGITS + CAPS + "-%°•"),
    "label": (19, " " + CAPS),
    # The two bottom rows sit where the round screen narrows, so they get a smaller label.
    "small": (17, " " + CAPS + "/"),
}


def render(name, size, chars):
    font = ImageFont.truetype(str(SOURCE), size)
    advance = round(font.getlength("0"))
    # Line height is the digit height, so vertical centring in the face is optical centring.
    top, bottom = font.getbbox("0")[1], font.getbbox("0")[3]
    height = bottom - top
    glyphs, x = [], 0
    for char in sorted(set(chars)):
        left, upper, right, lower = font.getbbox(char)
        glyphs.append((char, x, left, upper, max(right - left, 1), max(lower - upper, 1)))
        x += glyphs[-1][4] + 1
    sheet = Image.new("L", (x, max(g[5] for g in glyphs)), 0)
    draw = ImageDraw.Draw(sheet)
    lines = [
        f'info face="DejaVu Sans Mono Bold" size={size} bold=1 italic=0 charset="" unicode=1 '
        "stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1 outline=0",
        f"common lineHeight={height} base={height} scaleW={sheet.width} scaleH={sheet.height} "
        "pages=1 packed=0 alphaChnl=1 redChnl=0 greenChnl=0 blueChnl=0",
        f'page id=0 file="{name}.png"',
        f"chars count={len(glyphs)}",
    ]
    for char, gx, left, upper, width, tall in glyphs:
        draw.text((gx - left, -upper), char, font=font, fill=255)
        lines.append(f"char id={ord(char)} x={gx} y=0 width={width} height={tall} xoffset={left} "
                     f"yoffset={upper - top} xadvance={advance} page=0 chnl=15")
    sheet.save(OUT / f"{name}.png", optimize=True)
    (OUT / f"{name}.fnt").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"{name}: {size}px, {len(glyphs)} glyphs, advance {advance}, height {height}")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for font_name, (font_size, characters) in FONTS.items():
        render(font_name, font_size, characters)
