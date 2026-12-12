#!/usr/bin/env python3
"""Grok の1匹の絵を切り抜いて、アプリの絵（Assets の imageset）にする。

  python3 -I tools/cut-hero.py <Grokの絵> <名前>      例: cut-hero.py a3.jpg hero-bearded

- 主役の形は Mac の Vision（tools/subject-mask.swift）で取る。焦げ茶の太い縁があるので、型の境目はそのまま使える
- 余白を詰め、正方形の下端中央に置く（アプリは絵の下端を足場に合わせる）
- 書く先：Resources/Assets.xcassets/<名前>.imageset/<名前>.png（上書き）
Pillow は uvx で借りる（このスクリプトは標準ライブラリだけで動き、絵の処理だけ uvx に渡す）。
"""
import json
import pathlib
import subprocess
import sys
import tempfile

APP = pathlib.Path(__file__).resolve().parent.parent

PIL_STEP = r'''
import sys
from PIL import Image
src, mask, out = sys.argv[1:4]
im = Image.open(src).convert("RGB")
m = Image.open(mask).convert("L").resize(im.size)
rgba = im.copy(); rgba.putalpha(m)
box = m.point(lambda v: 255 if v > 24 else 0).getbbox()
c = rgba.crop(box)
pad = int(max(c.size) * 0.04)
n = max(c.size) + pad * 2
canvas = Image.new("RGBA", (n, n), (0, 0, 0, 0))
canvas.paste(c, ((n - c.width) // 2, n - pad - c.height), c)
canvas.thumbnail((1024, 1024), Image.LANCZOS)
canvas.save(out, optimize=True)
print(out, canvas.size)
'''


def main() -> None:
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    src, name = pathlib.Path(sys.argv[1]).resolve(), sys.argv[2]
    with tempfile.TemporaryDirectory() as tmp:
        mask = pathlib.Path(tmp) / "mask.png"
        subprocess.run(["swift", str(APP / "tools/subject-mask.swift"), str(src), str(mask)], check=True)
        dest = APP / f"Resources/Assets.xcassets/{name}.imageset"
        dest.mkdir(exist_ok=True)
        step = pathlib.Path(tmp) / "step.py"
        step.write_text(PIL_STEP)
        subprocess.run(["uvx", "-q", "--from", "pillow", "python", "-I", str(step), str(src), str(mask),
                        str(dest / f"{name}.png")], check=True)
        (dest / "Contents.json").write_text(json.dumps(
            {"images": [{"filename": f"{name}.png", "idiom": "universal"}], "info": {"author": "xcode", "version": 1}},
            indent=2) + "\n")


if __name__ == "__main__":
    main()
