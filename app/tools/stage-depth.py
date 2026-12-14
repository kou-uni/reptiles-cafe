"""舞台の板の「奥行き」を測って、傾けたときの視差に使う深さの絵を書く。

板（stage-day / stage-night）を Depth Anything V2（small、ローカルで推論）に通し、
壁＝1（奥）・カウンターの手前の縁＝0（手前）に揃えた深さを、小さな PNG にする。
アプリはこの深さで、板の各点を傾きに合わせてずらす（奥ほど大きく。app/Sources/Design/Parallax.swift）。
3匹の足もとの深さは StageDepth.swift に書く（役者を、立っている面と同じだけ動かすため）。

板を描き直したら、これを流し直す（app/ で）：
  uv run -q --with torch --with transformers --with pillow --with numpy python -I tools/stage-depth.py
役者の立ち位置（Stage.spot）だけ変えたときは、書いてある深さの絵から足もとだけ測り直す（推論しない）：
  uv run -q --with pillow --with numpy python -I tools/stage-depth.py --feet

測り方の決め：
- 壁（板の x0.5・y0.3）を奥、カウンターの天板の縁（x0.5・y0.635）を手前とし、その間を 0〜1 に伸ばす。
  それより手前（床・吊りランプ）は手前の 0 に揃える（床はボタンの下で見えない。広い幅を床に使わない）
- 手前の物の縁は少し太らせてからぼかす（引き伸ばしが、物ではなく壁の側に出るように）
"""
import json
import pathlib
import sys

import numpy as np
from PIL import Image, ImageFilter

HERE = pathlib.Path(__file__).resolve().parent.parent
ASSETS = HERE / "Resources/Assets.xcassets"
OUT = HERE / "Resources/Depth"
SWIFT = HERE / "Sources/Design/StageDepth.swift"
SIZE = (252, 448)
SPOTS = {"bearded": (0.2877, 0.6262), "leopard": (0.5853, 0.6713), "crested": (0.6845, 0.4548)}   # CafeStage.swift の Stage.spot


def near(model, path):
    from transformers import pipeline
    im = Image.open(path).convert("RGB")
    d = model(im)["predicted_depth"].squeeze().numpy().astype(np.float32)   # 大きいほど手前
    return np.array(Image.fromarray(d).resize(im.size, Image.BILINEAR))


def med(d, x, y, r=4):
    H, W = d.shape
    return float(np.median(d[int(y * H) - r:int(y * H) + r + 1, int(x * W) - r:int(x * W) + r + 1]))


def far_map(n):
    # パック9の板（12/14）：壁＝棚の奥の板（右の棚の中、何も置いていない所）、手前＝カウンターの手前（足元より下）
    wall, lip = med(n, 0.92, 0.38), med(n, 0.5, 0.72)
    f = np.clip((lip - n) / (lip - wall), 0, 1)          # 1 = 奥（壁）、0 = 手前
    im = Image.fromarray((f * 255).astype(np.uint8)).resize(SIZE, Image.BILINEAR)
    im = im.filter(ImageFilter.MinFilter(5))             # 手前（小さい値）を太らせる
    return im.filter(ImageFilter.GaussianBlur(3)), (wall, lip)


def feet_of(im):
    a = np.asarray(im.convert("L"), dtype=np.float32) / 255
    # 足の少し下（立っている面）の深さ
    return {sp: round(med(a, x, y + 0.008, 2), 3) for sp, (x, y) in SPOTS.items()}


def main():
    feet = {}
    if "--feet" in sys.argv[1:]:
        for part in ("day", "night"):
            feet[part] = feet_of(Image.open(OUT / f"stage-{part}-depth.png"))
            print(part, feet[part])
    else:
        from transformers import pipeline
        model = pipeline("depth-estimation", model="depth-anything/Depth-Anything-V2-Small-hf", device="cpu")
        OUT.mkdir(parents=True, exist_ok=True)
        for part in ("day", "night"):
            src = ASSETS / f"stage-{part}.imageset/stage-{part}.jpg"
            im, anchors = far_map(near(model, src))
            im.save(OUT / f"stage-{part}-depth.png", optimize=True)
            feet[part] = feet_of(im)
            print(part, "壁/縁", [round(v, 3) for v in anchors], feet[part])
    lines = ["// tools/stage-depth.py が書く。手で直さない（板を描き直したら、流し直す）",
             "import CoreGraphics", "",
             "/// 3匹の足もとの深さ（1 = 壁、0 = カウンターの手前の縁）。役者を、立っている面と同じだけ傾きでずらす",
             "enum StageDepth {",
             "    static func foot(_ sp: Species, night: Bool) -> CGFloat {",
             "        switch (sp, night) {"]
    for sp in SPOTS:
        for part in ("day", "night"):
            lines.append(f"        case (.{sp}, {'true' if part == 'night' else 'false'}): {feet[part][sp]}")
    lines += ["        }", "    }", "}", ""]
    SWIFT.write_text("\n".join(lines), encoding="utf-8")
    print(json.dumps(feet))


if __name__ == "__main__":
    sys.exit(main())
