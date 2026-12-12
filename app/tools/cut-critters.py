"""Grok のシートを、1ポーズずつの透明 PNG に切り分けてアプリの絵にする。

シート（art/grok/<名前>-<シート>.jpg）:
  moods  気分5つ（comfy sleepy cold hot unknown）→ critter-<種>-<気分>
  react  記録の顔4つ（eat relief unwell cheer）→ critter-<種>-<顔>
  cheer  お祝い1つ（動画のジャンプの1コマ）     → critter-<種>-cheer（react があればそちらが勝つ）
  orusuban.jpg（3匹で1枚）                     → scene-orusuban

使い方（app/ で）:
  for f in ../art/grok/*.jpg; do swift tools/subject-mask.swift $f /tmp/masks/$(basename $f .jpg).png; done
  uv run -q --with pillow --with numpy --with scipy python -I tools/cut-critters.py /tmp/masks
  型の無いシートは飛ばす（作り直したものだけ型を作ればいい）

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
SHEETS = {"moods": MOODS, "cheer": ["cheer"], "react": ["eat", "relief", "unwell", "cheer"]}   # この順に切る
MAX_SIDE = 720
MOON = np.array([236, 231, 220], np.float32)   # Palette.ink の夜の色


def load(path):
    return np.asarray(Image.open(path).convert("L"), dtype=np.float32) / 255


def cut(src, assets, maskdir):
    """src = シートの名前（拡張子なし）、assets = 左から順のアセット名"""
    from scipy import ndimage
    img = np.asarray(Image.open(os.path.join(ART, f"{src}.jpg")).convert("RGB"), dtype=np.float32)
    union = load(os.path.join(maskdir, f"{src}.png"))
    inst = [load(os.path.join(maskdir, f)) for f in sorted(os.listdir(maskdir))
            if f.startswith(f"{src}-") and f[len(src) + 1:-4].isdigit() and f.endswith(".png")]
    scene = assets[0].startswith("scene-")
    if not inst and len(assets) == 1:
        if scene:   # 型の小さな穴（座布団の模様）だけ埋める。子と子の間の大きなすき間は抜いたまま
            holes, k = ndimage.label(ndimage.binary_fill_holes(union > 0.5) & (union <= 0.5))
            sizes = ndimage.sum(np.ones_like(union), holes, range(1, k + 1))
            small = np.isin(holes, [i + 1 for i, z in enumerate(sizes) if z < 1500])
            union = np.maximum(union, small.astype(np.float32))
        inst = [union]
    if len(inst) != len(assets):
        sys.exit(f"{src}: 主役が {len(inst)} 体（{len(assets)} 体のはず）")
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
    for asset, alpha, mark, (a, b) in zip(assets, alphas, marks, boxes):
        a3 = alpha[..., None]   # ふちの背景色を引く（半透明の画素だけ。薄すぎる所は割り増ししない）
        rgb = np.where(a3 > 0.02, (img - (1 - a3) * bg) / np.maximum(a3, 0.35), img)
        rgb = np.clip(rgb, 0, 255)
        # 夜の版：灰色・墨色の印（？や線）だけ月の色にする。葉の緑や汗の青は変えない
        lum = rgb.mean(axis=2)
        sat = rgb.max(axis=2) - rgb.min(axis=2)
        ink = (mark > 0) & (lum < 140) & (sat < 50) & (not scene)   # 場面の絵は夜も同じ色
        night = rgb.copy()
        night[ink] = MOON
        cx = (a + b) // 2
        x0 = cx - width // 2
        sx0, sx1 = max(x0, 0), min(x0 + width, img.shape[1])
        set_dir = os.path.join(ASSETS, f"{asset}.imageset")
        os.makedirs(set_dir, exist_ok=True)
        files = []
        for suffix, colors in [("", rgb), ("-dark", night)]:
            rgba = np.dstack([colors, alpha * 255]).astype(np.uint8)
            piece = np.zeros((bottom - top, width, 4), np.uint8)
            piece[:, sx0 - x0:sx1 - x0] = rgba[top:bottom, sx0:sx1]
            im = Image.fromarray(piece, "RGBA")
            im.thumbnail((MAX_SIDE, MAX_SIDE), Image.LANCZOS)
            fn = f"{asset}{suffix}.png"
            im.save(os.path.join(set_dir, fn), optimize=True)
            entry = {"filename": fn, "idiom": "universal"}
            if suffix:
                entry["appearances"] = [{"appearance": "luminosity", "value": "dark"}]
            files.append(entry)
        json.dump({"images": files, "info": {"author": "xcode", "version": 1}},
                  open(os.path.join(set_dir, "Contents.json"), "w"), indent=2)
        out.append(f"{asset} {im.size[0]}x{im.size[1]} 夜の印 {int(ink.sum())}px")
    print(src, "|", ", ".join(out))


if __name__ == "__main__":
    md = sys.argv[1]
    for n, sp in SPECIES.items():
        for sheet, poses in SHEETS.items():
            src = f"{n}-{sheet}"
            if os.path.exists(os.path.join(ART, f"{src}.jpg")) and os.path.exists(os.path.join(md, f"{src}.png")):
                cut(src, [f"critter-{sp}-{p}" for p in poses], md)
    if os.path.exists(os.path.join(md, "orusuban.png")):
        cut("orusuban", ["scene-orusuban"], md)
