"""昼の絵から夜を作る。画素の位置は動かさず、光だけを変える（形は昼と同じ）。
Grok に夜を描かせると景色ごと描き変わるため（2026-12-13）。Grok の夜は色味の見本にだけ使う。
あわせて、昼と Grok の夜の線の重なりを測り、比べる表（compare-daynight-drift.jpg）を出す。

使い方: uv run --with numpy --with pillow --with scipy python app/tools/make-night.py [出力先]
"""
import sys, json
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as ndi

P9 = Path(__file__).resolve().parents[2] / 'art' / 'grok' / 'pack9'
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else P9; OUT.mkdir(parents=True, exist_ok=True)
VIEWS = [  # 名前, 表示名, 昼の絵, Grok の夜（色の見本）, 海があるか, 窓を灯す割合, 書き出す名前
    ('ny', 'ニューヨーク', P9/'view-1-ny-d.jpg', P9/'grok-night-1-ny.jpg', False, 0.22, 'view-1-ny-night.jpg'),
    ('hawaii', 'ハワイ', P9/'view-3-hawaii-d.jpg', P9/'grok-night-3-hawaii.jpg', True, 0.22, 'view-3-hawaii-night.jpg'),
    ('greece', 'ギリシャ', P9/'view-4-greece-c.jpg', P9/'grok-night-4-greece.jpg', True, 0.15, 'view-4-greece-night.jpg'),
]
rng = np.random.default_rng(7)

def load(p): return np.asarray(Image.open(p).convert('RGB'), float) / 255
def lum(a): return a[..., 0]*0.299 + a[..., 1]*0.587 + a[..., 2]*0.114
def sat(a): mx = a.max(-1); return (mx - a.min(-1)) / (mx + 1e-6)

def horizon(a):
    c = a[:, 600:980].mean(1)
    best, by = 0, 0
    for y in range(250, 1100):
        s = np.linalg.norm(c[y-8:y].mean(0) - c[y:y+8].mean(0))
        if s > best: best, by = s, y
    return by

def sky_mask(a, ylim):
    R, G, B = a[..., 0], a[..., 1], a[..., 2]; L = lum(a)
    m = ((B > R + 0.08) & (L > 0.25)) | ((L > 0.72) & (sat(a) < 0.22))
    m[ylim:] = False
    lab, n = ndi.label(m)
    top = [v for v in np.unique(lab[0]) if v]
    m = np.isin(lab, top)
    m = ndi.binary_closing(m, iterations=2)
    m = ndi.binary_fill_holes(m); m[ylim:] = False
    return m

def edges(a):
    g = lum(a); r = g.ravel().argsort().argsort().reshape(g.shape) / g.size
    e = np.hypot(ndi.sobel(r, 0), ndi.sobel(r, 1))
    return e > np.quantile(e, 0.88)

def agree(d, n):
    return float((d & ndi.binary_dilation(n, iterations=3)).sum() / d.sum())

def night_from_day(key, a, ref, sea, win_p):
    H, W, _ = a.shape; L = lum(a); yy = np.mgrid[0:H, 0:W][0]
    hy = horizon(a) if sea else 700
    sky = sky_mask(a, hy + 1)
    R, G, B = a[..., 0], a[..., 1], a[..., 2]
    water = np.zeros_like(sky)
    if sea:
        water = (~sky) & (yy > hy) & (((B > R + 0.12) & (B > 0.35)) | ((G > R + 0.12) & (B > R + 0.08)))
        water = ndi.binary_opening(water, iterations=1)
        lab, n = ndi.label(water); sz = ndi.sum(water, lab, range(1, n + 1))
        water = np.isin(lab, [i + 1 for i, s in enumerate(sz) if s > 3000])
    mx_, mn_ = a.max(-1), a.min(-1); dl_ = mx_ - mn_ + 1e-6
    hue = np.where(mx_ == R, ((G - B) / dl_) % 6, np.where(mx_ == G, (B - R) / dl_ + 2, (R - G) / dl_ + 4)) * 60
    veg = (hue > 55) & (hue < 190) & (sat(a) > 0.18) & (mx_ > 0.12) & ~water
    veg = ndi.binary_dilation(veg, iterations=3)
    allow = np.ones_like(sky)
    if key == 'hawaii':  # 窓があるのはホテルの並びだけ。ヤシ・浜・道には灯さない
        xx = np.mgrid[0:H, 0:W][1]; allow = (yy < 760) | ((xx < 150) & (yy < 1050))
    # 地上：明るさを落として青へ寄せ、Grok の夜の色味（灯りを除く）に合わせる
    g = (a ** 1.6) * np.array([0.55, 0.62, 0.95])
    ground = ~sky
    rl = lum(ref); rm = (rl < 0.55); rm[: int(H * 0.35)] = False
    for c in range(3):
        x = g[..., c][ground]; r = ref[..., c][rm]
        g[..., c] = np.where(ground, (g[..., c] - x.mean()) / (x.std() + 1e-6) * r.std() * 1.05 + r.mean(), g[..., c])
    # 海：昼の水色のままにしない。暗く、深い青へ
    g[water] = g[water] * np.array([0.50, 0.60, 0.86])
    # 空：Grok の夜の空の色でグラデーション、雲は昼の位置のまま淡く
    top = ref[:80][rl[:80] < 0.5].mean(0)
    low = np.clip(top * 1.9, 0, 1)
    t = np.clip(yy / max(hy, 1), 0, 1)[..., None]
    grad = top * (1 - t) + low * t
    base = np.zeros(H)
    for y in range(H):
        row = L[y][sky[y]]
        base[y] = np.percentile(row, 20) if row.size > 10 else (base[y - 1] if y else 0.7)
    cloud = np.clip((L - base[:, None]) / 0.25, 0, 1)
    skyc = grad + cloud[..., None] * np.array([0.10, 0.11, 0.14])
    soft = ndi.gaussian_filter(sky.astype(float), 1.0)[..., None]
    out = skyc * soft + g * (1 - soft)
    # 星：雲のない空に、はっきりした点
    cand = np.argwhere(sky & (cloud < 0.05) & (yy < hy * 0.75))
    for y, x in cand[rng.choice(len(cand), size=min(140, len(cand)), replace=False)]:
        s = 1 if rng.random() < 0.7 else 2
        out[y:y+s, x:x+s] = np.array([0.95, 0.94, 0.86]) * rng.uniform(0.7, 1.0)
    moon = None
    if sea:
        # 月：右上の、雲がいちばん薄い所。縁ははっきり、にじみ無し
        dens = ndi.uniform_filter(cloud + (~sky) * 2.0, 120)
        ys, xs = np.mgrid[190:min(400, hy - 90), 720:860]
        k = np.argmin(dens[ys, xs]); my, mx = int(ys.flat[k]), int(xs.flat[k]); r = 52
        moon = (mx, my, r)
        sub = 4; yv, xv = np.mgrid[my-r-2:my+r+2, mx-r-2:mx+r+2]
        acc = np.zeros(yv.shape)
        for i in range(sub):
            for j in range(sub):
                acc += ((yv + (i + .5) / sub - my) ** 2 + (xv + (j + .5) / sub - mx) ** 2) <= r * r
        cov = (acc / sub ** 2)[..., None]
        tex = np.ones(yv.shape)
        for _ in range(9):
            cy, cx = my + rng.uniform(-.6, .6) * r, mx + rng.uniform(-.6, .6) * r
            rr = rng.uniform(.08, .2) * r
            tex -= 0.06 * np.exp(-(((yv - cy) ** 2 + (xv - cx) ** 2) / (2 * rr * rr)))
        mc = np.array([0.98, 0.95, 0.84]) * tex[..., None]
        reg = out[my-r-2:my+r+2, mx-r-2:mx+r+2]
        out[my-r-2:my+r+2, mx-r-2:mx+r+2] = mc * cov + reg * (1 - cov)
        # 月の道：月の真下の海に、横向きの短い光の筋
        nz = ndi.gaussian_filter(rng.random((H, W)), (1.0, 6.0)); nz = (nz - nz.mean()) / nz.std()
        hw = 16 + (yy - hy).clip(0) * 0.22
        fall = np.clip(1 - np.abs(np.mgrid[0:H, 0:W][1] - mx) / hw, 0, 1)
        streak = water & (yy > hy + 2) & (nz > 1.3 - fall * 1.1) & (fall > 0)
        out[streak] = out[streak] * 0.25 + np.array([0.95, 0.92, 0.78]) * 0.75
    # 窓の灯り：壁の上の小さな暗い点を、一部だけ灯す
    Ls = ndi.uniform_filter(L, 9)
    cand = (L < Ls - 0.08) & ~sky & ~water & ~veg & allow & (yy > (hy if sea else 0))
    lab, n = ndi.label(cand); objs = ndi.find_objects(lab)
    sz = ndi.sum(cand, lab, range(1, n + 1)); lit = 0
    for i, sl in enumerate(objs):
        h, w = sl[0].stop - sl[0].start, sl[1].stop - sl[1].start
        if 5 <= sz[i] <= 45 and 2 <= h <= 10 and 2 <= w <= 8 and rng.random() < win_p:
            m = np.ones((h, w), bool)
            col = np.array([1.0, 0.80, 0.42]) if rng.random() < 0.85 else np.array([0.96, 0.93, 0.82])
            out[sl][m] = col * rng.uniform(0.8, 1.0); lit += 1
    if key == 'ny':
        box = (slice(200, 380), slice(400, 485))
        m = ~sky[box]
        sub = out[box]; gold = (lum(a[box]) ** 1.5)[..., None] * np.array([1.0, 0.75, 0.33]) + np.array([0.05, 0.03, 0.0])
        sub[m] = np.clip(gold[m], 0, 1); out[box] = sub
    out = np.clip(out, 0, 1)
    dbg = a.copy(); dbg[sky] = dbg[sky] * 0.4 + np.array([1, 0, 1]) * 0.6
    dbg[water] = dbg[water] * 0.4 + np.array([0, 1, 1]) * 0.6
    if sea: dbg[hy - 1:hy + 2] = [1, 0, 0]
    return out, dbg, dict(horizon=hy, moon=moon, lit=lit, sky_px=int(sky.sum()), water_px=int(water.sum()))

font = ImageFont.truetype('/System/Library/Fonts/ヒラギノ角ゴシック W6.ttc', 24)
TW, TH = 270, 480
cols = ['昼（使う絵）', 'Grok の夜', '重ね 赤=昼 青=夜', 'こちらで作った夜', '空(紫)・海(水色)']
sheet = Image.new('RGB', (TW * 5, (TH + 44) * 3 + 44), 'white'); d = ImageDraw.Draw(sheet)
for j, c in enumerate(cols): d.text((j * TW + 8, 8), c, fill='black', font=font)
info = {}
for i, (key, name, dp, gp, sea, wp, outname) in enumerate(VIEWS):
    a = load(dp); ref = load(gp)
    de, ge = edges(a), edges(ref)
    ov = np.full(a.shape, 0.12); ov[de] = [1, 0.25, 0.25]; ov[ge] = [0.3, 0.7, 1]; ov[de & ge] = [1, 1, 1]
    night, dbg, meta = night_from_day(key, a, ref, sea, wp)
    meta['agree_grok'] = round(agree(de, ge), 3); meta['agree_self'] = round(agree(de, edges(night)), 3)
    info[key] = meta
    Image.fromarray((night * 255).astype(np.uint8)).save(OUT / outname, quality=92)
    y0 = 44 + i * (TH + 44)
    d.text((8, y0 + 6), f'{name}　昼と Grok の夜の線の一致 {meta["agree_grok"]:.0%}（別の景色どうしでも 53%）', fill='black', font=font)
    for j, arr in enumerate([a, ref, ov, night, dbg]):
        sheet.paste(Image.fromarray((arr * 255).astype(np.uint8)).resize((TW, TH)), (j * TW, y0 + 40))
sheet.save(OUT / 'compare-daynight-drift.jpg', quality=88)
# 偶然の一致の目安：別の景色どうし
base = agree(edges(load(VIEWS[0][2])), edges(load(VIEWS[2][3])))
info['chance_ny_vs_greece_night'] = round(base, 3)
print(json.dumps(info, ensure_ascii=False, indent=1))
