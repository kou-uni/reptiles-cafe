"""景色をフレームの窓にはめる（パック9）。

窓ガラスのマゼンタを探し（fill-frame.py と同じ見分け方）、そこへ景色を入れる。
縁の混ざった画素は、マゼンタの分だけ景色に替える（観測 = w*マゼンタ + (1-w)*枠 とみる）。

置き方は3つ。
- 何も渡さない：景色を窓いっぱいに覆う大きさにする（--zoom で拡大、--ax/--ay で寄せる）
- --fit x0,y0,x1,y1：その範囲を覆う大きさにする（例：アプリで見える窓の部分 140,348,564,1143）
- --horizon と --eye：景色の地平線（絵の上から 0〜1）を、部屋の目の高さ（フレームの y）に合わせる
景色が届かない窓の端は、景色の端の色をのばしてぼかして埋める（アプリでは隠れる所に使う）。

  uv run -q --with numpy --with pillow python -I app/tools/compose-view.py \
      art/grok/pack9/frame-2.jpg art/grok/pack9/view-1-ny-b.jpg out.jpg [--fit 140,348,564,1143]
"""
import argparse
import numpy as np
from PIL import Image, ImageFilter

ap = argparse.ArgumentParser()
ap.add_argument('frame'); ap.add_argument('view'); ap.add_argument('out')
ap.add_argument('--fit', help='この範囲を覆う大きさにする: x0,y0,x1,y1（省略時は窓全体）')
ap.add_argument('--zoom', type=float, default=1.0, help='覆う大きさに対する倍率（1.0 以上）')
ap.add_argument('--ax', type=float, default=0.5, help='景色の横のどこを範囲の真ん中に置くか（0〜1）')
ap.add_argument('--ay', type=float, default=0.5, help='景色の縦のどこを範囲の真ん中に置くか（0〜1）')
ap.add_argument('--horizon', type=float, help='景色の地平線の高さ（絵の上から 0〜1）。--eye と組で使う')
ap.add_argument('--eye', type=float, help='部屋の目の高さ（フレームの y）。地平線をここに合わせる')
a = ap.parse_args()

fr = np.asarray(Image.open(a.frame).convert('RGB')).astype(float)
H, W, _ = fr.shape
r, g, b = fr[..., 0], fr[..., 1], fr[..., 2]
ratio = (np.minimum(r, b) - g) / (np.maximum(np.maximum(r, g), b) + 1)
w = np.clip((ratio - 0.15) / 0.2, 0, 1)
ys, xs = np.where(w > 0.5)
wx0, wx1, wy0, wy1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
mag = fr[w > 0.99].mean(0)                       # このフレームのマゼンタ（実測）

x0, y0, x1, y1 = (int(t) for t in a.fit.split(',')) if a.fit else (wx0, wy0, wx1, wy1)
v = Image.open(a.view).convert('RGB')
s = max((x1 - x0) / v.width, (y1 - y0) / v.height) * max(a.zoom, 1.0)
vw, vh = round(v.width * s), round(v.height * s)
va = np.asarray(v.resize((vw, vh), Image.LANCZOS)).astype(float)
dx = int(round(np.clip((x0 + x1) / 2 - a.ax * vw, x1 - vw, x0)))   # 範囲を必ず覆う
dy = int(round(np.clip((y0 + y1) / 2 - a.ay * vh, y1 - vh, y0)))
if a.horizon is not None and a.eye is not None:
    dy = int(round(max(a.eye - a.horizon * vh, wy1 - vh)))

# 景色を置く。届かない所は端の色をのばし、ぼかしてなじませる
yi, xi = np.arange(H) - dy, np.arange(W) - dx
canvas = va[np.clip(yi, 0, vh - 1)][:, np.clip(xi, 0, vw - 1)]
inside = ((yi >= 0) & (yi < vh))[:, None] & ((xi >= 0) & (xi < vw))[None, :]
if not inside[wy0:wy1, wx0:wx1].all():
    soft = np.asarray(Image.fromarray(canvas.astype(np.uint8)).filter(ImageFilter.GaussianBlur(25))).astype(float)
    canvas = np.where(inside[..., None], canvas, soft)

W3 = w[..., None]
out = fr + W3 * (canvas - mag)                   # 縁：混ざったマゼンタの分だけ入れ替える
out = np.where(W3 >= 0.99, canvas, out)          # ガラスの中：景色そのもの
Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(a.out, quality=90)
print(f'window x{wx0}-{wx1} y{wy0}-{wy1}  view {vw}x{vh} at ({dx},{dy})')
