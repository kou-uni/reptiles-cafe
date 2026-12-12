"""Grok の気分シート（5つ並び）を、気分ごとの透明 PNG に切り分けてアプリの絵にする。

使い方（app/ で）:
  for f in ../art/grok/*-moods.jpg; do swift tools/subject-mask.swift $f /tmp/masks/$(basename $f .jpg).png; done
  uv run -q --with pillow --with numpy --with scipy python -I tools/cut-critters.py /tmp/masks

- 形は Vision の1体ずつの型（subject-mask.swift）。しっぽが隣に重なっても混ざらない
- 型の外で「背景よりはっきり暗い塊」（？や汗のしずく）は、いちばん近い子に付ける
- 5つは同じ倍率・同じ高さの枠で切る（並べたときに大きさが揃う）
- ふちの白い滲みは背景色を引いて落とす（夜の暗い地で白い縁が出ないように）
- 夜の版（-dark）も書く。灰色の？や線は、暗い地では見えないので月の色にする
"""
import json, os, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, "..", "..", "art", "grok")
ASSETS = os.path.join(HERE, "..", "Resources", "Assets.xcassets")
SPECIES = {"torobi": "bearded", "kasure": "leopard", "oboro": "crested"}
MOODS = ["comfy", "sleepy", "cold", "hot", "unknown"]   # シートの左から
MAX_SIDE = 720
MOON = np.array([236, 231, 220], np.float32)   # Palette.ink の夜の色


def load(path):
    return np.asarray(Image.open(path).convert("L"), dtype=np.float32) / 255


def cut(name, maskdir):
    from scipy import ndimage
    img = np.asarray(Image.open(os.path.join(ART, f"{name}-moods.jpg")).convert("RGB"), dtype=np.float32)
    union = load(os.path.join(maskdir, f"{name}-moods.png"))
    inst = [load(os.path.join(maskdir, f)) for f in sorted(os.listdir(maskdir))
            if f.startswith(f"{name}-moods-") and f.endswith(".png")]
    if len(inst) != len(MOODS):
        sys.exit(f"{name}: 主役が {len(inst)} 体（{len(MOODS)} 体のはず）")
    inst.sort(key=lambda m: (np.arange(m.shape[1]) * m.sum(axis=0)).sum() / m.sum())   # 左から
    # 型を少し広げて、描かれた輪郭の線を欠けさせない（欠けると夜の地で点々に見える）
    inst = [ndimage.gaussian_filter(ndimage.grey_dilation(m, size=(5, 5)), 1.0) for m in inst]

    bg = np.median(img[union < 0.01], axis=0)
    dist = np.max(bg - img, axis=2)                       # 背景より暗い量
    extra = np.clip((dist - 45) / 35, 0, 1) * (union < 0.05)   # 型の外の「？」「しずく」
    lab, n = ndimage.label(extra > 0.1)
    far = [ndimage.distance_transform_edt(m < 0.5) for m in inst]   # いちばん近い子に付ける
    alphas = [m.copy() for m in inst]
    marks = [np.zeros_like(m) for m in inst]
    for c in range(1, n + 1):
        ys, xs = np.where(lab == c)
        if len(ys) < 30:      # 紙の地のざらつき
            continue
        cy, cx = int(ys.mean()), int(xs.mean())
        k = int(np.argmin([f[cy, cx] for f in far]))
        alphas[k] = np.maximum(alphas[k], extra * (lab == c))
        marks[k] = np.maximum(marks[k], (lab == c).astype(np.float32))

    pad = int(img.shape[0] * 0.02)
    rows = np.where(np.maximum.reduce(alphas).max(axis=1) > 0.1)[0]
    top, bottom = max(rows.min() - pad, 0), min(rows.max() + pad, img.shape[0])
    boxes = []
    for a in alphas:
        xs = np.where(a.max(axis=0) > 0.1)[0]
        boxes.append((xs.min(), xs.max()))
    width = max(b - a for a, b in boxes) + 2 * pad

    out = []
    for mood, alpha, mark, (a, b) in zip(MOODS, alphas, marks, boxes):
        a3 = alpha[..., None]   # ふちの背景色を引く（半透明の画素だけ。薄すぎる所は割り増ししない）
        rgb = np.where(a3 > 0.02, (img - (1 - a3) * bg) / np.maximum(a3, 0.35), img)
        rgb = np.clip(rgb, 0, 255)
        # 夜の版：灰色・墨色の印（？や線）だけ月の色にする。葉の緑や汗の青は変えない
        lum = rgb.mean(axis=2)
        sat = rgb.max(axis=2) - rgb.min(axis=2)
        ink = (mark > 0) & (lum < 140) & (sat < 50)
        night = rgb.copy()
        night[ink] = MOON
        cx = (a + b) // 2
        x0 = cx - width // 2
        sx0, sx1 = max(x0, 0), min(x0 + width, img.shape[1])
        set_dir = os.path.join(ASSETS, f"critter-{SPECIES[name]}-{mood}.imageset")
        os.makedirs(set_dir, exist_ok=True)
        files = []
        for suffix, colors in [("", rgb), ("-dark", night)]:
            rgba = np.dstack([colors, alpha * 255]).astype(np.uint8)
            piece = np.zeros((bottom - top, width, 4), np.uint8)
            piece[:, sx0 - x0:sx1 - x0] = rgba[top:bottom, sx0:sx1]
            im = Image.fromarray(piece, "RGBA")
            im.thumbnail((MAX_SIDE, MAX_SIDE), Image.LANCZOS)
            fn = f"critter-{SPECIES[name]}-{mood}{suffix}.png"
            im.save(os.path.join(set_dir, fn), optimize=True)
            entry = {"filename": fn, "idiom": "universal"}
            if suffix:
                entry["appearances"] = [{"appearance": "luminosity", "value": "dark"}]
            files.append(entry)
        json.dump({"images": files, "info": {"author": "xcode", "version": 1}},
                  open(os.path.join(set_dir, "Contents.json"), "w"), indent=2)
        out.append(f"{mood} {im.size[0]}x{im.size[1]} 夜の印 {int(ink.sum())}px")
    print(name, "→", SPECIES[name], "|", ", ".join(out))


if __name__ == "__main__":
    for n in SPECIES:
        cut(n, sys.argv[1])
