"""景色をフレームの窓にはめる（パック9）。

窓ガラスのマゼンタを探し（fill-frame.py と同じ見分け方）、そこへ景色を入れる。
景色は窓を覆う大きさに合わせ（--zoom で拡大）、景色のどこを窓の真ん中に置くかを --ax/--ay で決める。
縁の混ざった画素は、マゼンタの分だけ景色に替える（観測 = w*マゼンタ + (1-w)*枠 とみる）。

  uv run -q --with numpy --with pillow python -I app/tools/compose-view.py \
      art/grok/pack9/frame-2.jpg art/grok/pack9/view-1-ny.jpg out.jpg [--zoom 1.0] [--ax 0.5] [--ay 0.5]
"""
import argparse
import numpy as np
from PIL import Image

ap = argparse.ArgumentParser()
ap.add_argument('frame'); ap.add_argument('view'); ap.add_argument('out')
ap.add_argument('--zoom', type=float, default=1.0, help='窓を覆う大きさに対する倍率（1.0 以上）')
ap.add_argument('--ax', type=float, default=0.5, help='景色の横のどこを窓の真ん中に置くか（0〜1）')
ap.add_argument('--ay', type=float, default=0.5, help='景色の縦のどこを窓の真ん中に置くか（0〜1）')
a = ap.parse_args()

fr = np.asarray(Image.open(a.frame).convert('RGB')).astype(float)
r, g, b = fr[..., 0], fr[..., 1], fr[..., 2]
ratio = (np.minimum(r, b) - g) / (np.maximum(np.maximum(r, g), b) + 1)
w = np.clip((ratio - 0.15) / 0.2, 0, 1)
ys, xs = np.where(w > 0.5)
x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
mag = fr[w > 0.99].mean(0)                       # このフレームのマゼンタ（実測）

v = Image.open(a.view).convert('RGB')
s = max((x1 - x0) / v.width, (y1 - y0) / v.height) * max(a.zoom, 1.0)
vw, vh = round(v.width * s), round(v.height * s)
v = v.resize((vw, vh), Image.LANCZOS)
cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
dx = int(round(np.clip(cx - a.ax * vw, x1 - vw, x0)))   # 窓を必ず覆う範囲に収める
dy = int(round(np.clip(cy - a.ay * vh, y1 - vh, y0)))
canvas = np.zeros_like(fr)
canvas[max(dy, 0):dy + vh, max(dx, 0):dx + vw] = np.asarray(v).astype(float)[max(-dy, 0):fr.shape[0] - dy, max(-dx, 0):fr.shape[1] - dx]

W = w[..., None]
out = fr + W * (canvas - mag)                    # 縁：混ざったマゼンタの分だけ入れ替える
out = np.where(W >= 0.99, canvas, out)           # ガラスの中：景色そのもの
Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(a.out, quality=90)
print(f'window x{x0}-{x1} y{y0}-{y1}  view {vw}x{vh} at ({dx},{dy})')
