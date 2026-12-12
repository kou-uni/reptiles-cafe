#!/usr/bin/env -S uvx -q --from pillow python -I
"""Grok で描いたアイコン（grok-pack-4 の ★4）を AppIcon に入れる。

  tools/install-icon.py <Grokの絵> [--box x,y,一辺] [--preview 見本.jpg]

- 絵から正方形を切る。--box が無ければ中央の最大の正方形
- 1024×1024・透明なしの PNG を3枚書く：ふつう／ダーク（少し暗く）／色付き用（白黒）
- --preview で、ホーム画面の大きさ（60pt@3x）に縮めて角を丸めた見本を、明るい壁紙と暗い壁紙に並べて書く
旧 make-icon.sh（ベクターの絵から組む）の考え方はやめた。アイコンは1枚の絵として描かせる。
"""
import argparse
import pathlib

from PIL import Image, ImageDraw, ImageEnhance, ImageOps

ICONSET = pathlib.Path(__file__).resolve().parent.parent / "Resources/Assets.xcassets/AppIcon.appiconset"


def square(im: Image.Image, box: str | None) -> Image.Image:
    if box:
        x, y, n = (int(v) for v in box.split(","))
        return im.crop((x, y, x + n, y + n))
    n = min(im.size)
    x, y = (im.width - n) // 2, (im.height - n) // 2
    return im.crop((x, y, x + n, y + n))


def rounded(im: Image.Image, px: int) -> Image.Image:
    small = im.resize((px, px), Image.LANCZOS)
    mask = Image.new("L", (px, px), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, px - 1, px - 1), radius=int(px * 0.225), fill=255)
    small.putalpha(mask)
    return small


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("--box")
    ap.add_argument("--preview")
    a = ap.parse_args()

    base = square(Image.open(a.src).convert("RGB"), a.box).resize((1024, 1024), Image.LANCZOS)
    dark = ImageEnhance.Brightness(base).enhance(0.82)
    tinted = ImageOps.autocontrast(ImageOps.grayscale(base)).convert("RGB")
    for name, im in (("icon-1024.png", base), ("icon-1024-dark.png", dark), ("icon-1024-tinted.png", tinted)):
        im.save(ICONSET / name, optimize=True)
        print("書いた", ICONSET / name)

    if a.preview:
        px, gap = 180, 40
        sheet = Image.new("RGB", (px * 3 + gap * 4, (px + gap * 2) * 2), "#F2EBDD")
        ImageDraw.Draw(sheet).rectangle((0, px + gap * 2, sheet.width, sheet.height), fill="#1C1C1E")
        for row in range(2):
            for i, im in enumerate((base, dark, tinted)):
                sheet.paste(rounded(im, px), (gap + i * (px + gap), gap + row * (px + gap * 2)), rounded(im, px))
        sheet.save(a.preview, quality=88)
        print("見本", a.preview)


if __name__ == "__main__":
    main()
