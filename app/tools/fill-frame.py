"""パック9のフレームの下ごしらえ。

本人が良いとした空の部屋（art/grok/pack9/frame-1.jpg）の、棚の下2段の奥（マゼンタ）を
上の段と同じ濃い木にし、窓の上の壁（マゼンタ）を濃い壁の色にする。窓ガラスのマゼンタは残す。
木目は2段目の奥から写し、影はマゼンタの濃さから移す。
使い方: uv run -q --with numpy --with pillow python -I fill-frame.py frame-1.jpg frame-2.jpg
"""
import sys, numpy as np
from PIL import Image, ImageFilter
src, out = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGB'); a = np.asarray(im).astype(float)
r, g, b = a[..., 0], a[..., 1], a[..., 2]
ratio = (np.minimum(r, b) - g) / (np.maximum(np.maximum(r, g), b) + 1)
w = np.clip((ratio - 0.15) / 0.2, 0, 1)   # magenta-ness 0..1, works for dark magenta too
wd = np.asarray(Image.fromarray((w * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))).astype(float) / 255
H, W = w.shape
lum = a.mean(2)
res = a.copy()
# wood texture from compartment 2 back, rows flattened
tx = a[400:576, 616:999].copy()
rowm = tx.mean(1)  # (rows, 3) per-channel row means
kern = np.ones(9) / 9
rowm_s = np.stack([np.convolve(np.pad(rowm[:, c], 4, mode='edge'), kern, 'valid') for c in range(3)], 1)
flat = tx / rowm_s[:, None, :]                   # ~1.0 in every channel, grain only
lit = a[430:576, 616:999].reshape(-1, 3).mean(0)  # lit back color
def fill_box(y0, y1, x0, x1):
    hh, ww = y1 - y0, x1 - x0
    reps = [flat if i % 2 == 0 else flat[::-1] for i in range(hh // flat.shape[0] + 2)]
    t = np.concatenate(reps, 0)[:hh]
    t = np.pad(t, ((0, 0), (0, max(0, ww - t.shape[1])), (0, 0)), mode="reflect")[:, :ww]
    m = lum[y0:y1, x0:x1]; mw = w[y0:y1, x0:x1]
    ref = np.percentile(m[mw > 0.9], 97)
    shade = np.clip(m / ref, 0.2, 1.05)
    shade = np.asarray(Image.fromarray((shade * 200).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3))).astype(float) / 200
    fill = t * lit[None, None, :] * shade[..., None]
    k = wd[y0:y1, x0:x1][..., None]
    res[y0:y1, x0:x1] = res[y0:y1, x0:x1] * (1 - k) + fill * k
fill_box(605, 952, 612, 1004)
fill_box(975, 1172, 612, 1004)
wall = np.array([0x3A, 0x2B, 0x22], float)
wd7 = np.asarray(Image.fromarray((w * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(7))).astype(float) / 255
for (y0, y1, x0, x1) in [(0, 146, 0, 594), (0, 86, 585, 1008)]:
    k = wd7[y0:y1, x0:x1][..., None]
    res[y0:y1, x0:x1] = res[y0:y1, x0:x1] * (1 - k) + wall * k
Image.fromarray(np.clip(res, 0, 255).astype(np.uint8)).save(out, quality=92)
left = (w > 0.5)
print('magenta left (window):', round(left[:, :600].mean(), 3), 'right of 600:', int(left[:, 612:].sum()))
