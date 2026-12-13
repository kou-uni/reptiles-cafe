"""パック9のパーツを部屋に仮置きして並べる（12/13。置き場所はまだ仮）。

Grok が1枚ずつ描いたパーツ（art/grok/pack9/parts/grok-*.jpg）の背景（マゼンタ／緑）を抜き、
昼のニューヨークを窓にはめた部屋（frame-2 + view-1-ny-d、compose-view.py の --fit 140,348,564,1143）へ
3匹といっしょに置く。アプリで見える範囲（140,192,837,1285）で切り、上の見出しの帯は暗くする。

並べるのは2通り：a（W1 の木 a・吊り鉢 a・スポット a）と b（それぞれ b）。
下の段に、木 a の横枝のアップ（Grok が枝の上に小さなトカゲを描いていた所）を付ける。

  uv run -q --with numpy --with pillow --with scipy python -I app/tools/compose-parts.py [出力先]

出力先（既定 art/grok/pack9）に compare-parts-room.jpg を書く。
抜いたパーツの PNG は書かない（アプリへの取り込みは、置き場所が決まってから）。
"""
import subprocess, sys, tempfile
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

R = Path(__file__).resolve().parents[2]
PARTS = R / 'art/grok/pack9/parts'
APP = R / 'app/Resources/Video'
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else R / 'art/grok/pack9'
CROP = (140, 192, 837, 1285)   # アプリで見える範囲
HEADER = 156                   # 切った絵の上から、見出しの帯の高さ


def key(path, bg):
    """背景色を抜く。k = 背景色らしさ。縁に残る背景色は差し引く。"""
    a = np.asarray(Image.open(path).convert('RGB')).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]; mx = a.max(-1) + 1
    k = (np.minimum(r, b) - g) / mx if bg == 'magenta' else (g - np.maximum(r, b)) / mx
    alpha = 1 - np.clip((k - 0.12) / 0.18, 0, 1)
    alpha[alpha < 0.04] = 0
    if bg == 'magenta':
        m = np.clip(np.minimum(r, b) - g, 0, None); a[..., 0] -= m * 0.9; a[..., 2] -= m * 0.9
    else:
        m = np.clip(g - np.maximum(r, b), 0, None); a[..., 1] -= m * 0.9
    return np.dstack([np.clip(a, 0, 255), alpha * 255]).astype(np.uint8)


def pieces(rgba, n_expect, merge=25):
    """1枚に複数描いた鉢を、近い画素ごとに分けて左から並べる。"""
    al = rgba[..., 3] > 20
    lab, n = ndi.label(ndi.binary_dilation(al, iterations=merge))
    sizes = ndi.sum(al, lab, range(1, n + 1))
    keep = sorted(np.argsort(sizes)[::-1][:n_expect] + 1, key=lambda i: ndi.center_of_mass(lab == i)[1])
    outs = []
    for i in keep:
        x = rgba.copy(); x[..., 3] = np.where(lab == i, x[..., 3], 0)
        ys, xs = np.where((lab == i) & al)
        outs.append(Image.fromarray(x).crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)))
    return outs


SRC = {  # 名前: (ファイル, 背景, 切り分ける数)
    'stage': ('grok-t1-stage', 'magenta', 1), 'shelter': ('grok-h1-shelter', 'green', 1),
    'tree-a': ('grok-w1-tree-a', 'magenta', 1), 'tree-b': ('grok-w1-tree-b', 'magenta', 1),
    'lamp-on': ('grok-b1-lamp-on', 'magenta', 1),
    'spot-a': ('grok-s1-spot-a', 'magenta', 1), 'spot-b': ('grok-s1-spot-b', 'magenta', 1),
    'plant-dry': ('grok-p1-dry', 'magenta', 3), 'plant-shade': ('grok-p2-shade', 'magenta', 3),
    'plant-hang-a': ('grok-p3-hang-a', 'magenta', 2), 'plant-hang-b': ('grok-p3-hang-b', 'magenta', 2),
}
cut = {}
for name, (f, bg, n) in SRC.items():
    for j, p in enumerate(pieces(key(PARTS / f'{f}.jpg', bg), n)):
        cut[name if n == 1 else f'{name}-{j + 1}'] = p


def fit(im, w=None, h=None):
    s = (w / im.width) if w else (h / im.height)
    return im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)


def actor(sp, h):
    a = Image.open(APP / f'actor-{sp}-idle.png').convert('RGBA')
    return fit(a.crop(a.getchannel('A').getbbox()), h=h)


def room_base(tmp):
    out = Path(tmp) / 'room-ny-day.jpg'
    subprocess.run([sys.executable, '-I', str(R / 'app/tools/compose-view.py'),
                    str(R / 'art/grok/pack9/frame-2.jpg'), str(R / 'art/grok/pack9/view-1-ny-d.jpg'), str(out),
                    '--fit', '140,348,564,1143'], check=True, stdout=subprocess.DEVNULL)
    return Image.open(out).convert('RGBA')


def build(base, tree_name, hang_name, spot_name):
    P = base.copy(); d = ImageDraw.Draw(P)
    put = lambda im, cx, foot: P.alpha_composite(im, (round(cx - im.width / 2), round(foot - im.height)))
    hang = lambda im, cx, top: P.alpha_composite(im, (round(cx - im.width / 2), round(top)))
    # 奥から：棚の上の鉢（おぼろの後ろは棚の濃い木のまま空ける）
    put(fit(cut['plant-shade-2'], h=150), 790, 590)
    put(fit(cut['plant-shade-1'], h=140), 640, 962)
    put(fit(cut['plant-dry-2'], h=200), 790, 962)
    # カウンターの奥：窓の隅のサボテン、右端のモンステラ
    put(fit(cut['plant-dry-1'], h=300), 175, 1215)
    put(fit(cut['plant-shade-3'], h=330), 850, 1225)
    # 木（おぼろ）：鉢を右の端に寄せ、横枝を棚の前に出す。枝の上面は左寄りの列のいちばん上の画素
    tree = fit(cut[tree_name], h=600); tx, tf = 815, 1258; put(tree, tx, tf)
    al = np.asarray(tree.getchannel('A')) > 60; H, W = al.shape
    tops = [np.argmax(al[:, c]) for c in range(int(W * 0.04), int(W * 0.22)) if al[:, c].any()]
    bx = tx - W / 2 + W * 0.15; branch_y = tf - H + int(np.median(tops))
    # ステージ（とろび）とシェルター（かすれ）：入口が、かすれの背中に来る大きさ
    st = fit(cut['stage'], w=380); put(st, 290, 1262)
    put(fit(cut['shelter'], w=300), 560, 1266)
    put(fit(cut['plant-dry-3'], h=105), 205, 1288)
    # 3匹
    put(actor('crested', 200), bx + 45, branch_y + 8)
    put(actor('bearded', 200), 290, 1262 - st.height + st.height * 0.40)
    put(actor('leopard', 165), 565, 1284)
    # 上から下がるもの：バスクライト（コードを上まで伸ばす）、スポット3灯、吊るす鉢
    lamp = fit(cut['lamp-on'], w=150); top = 760 - lamp.height; LX = 290
    cxs = np.where((np.asarray(lamp.getchannel('A'))[:6] > 100).any(0))[0]
    if cxs.size:
        cx = LX - lamp.width / 2 + cxs.mean()
        d.line([(cx, 0), (cx, top + 3)], fill=(20, 20, 22, 255), width=max(2, cxs.size // 2))
    hang(lamp, LX, top)
    sp = fit(cut[spot_name], h=95)
    for x in (230, 520, 770): hang(sp, x, 350)
    for j, (x, t) in enumerate(((185, 300), (640, 280))):
        hang(fit(cut[f'{hang_name}-{j + 1}'], h=300 if j == 0 else 260), x, t)
    a = np.asarray(P.convert('RGB').crop(CROP)).astype(float); a[:HEADER] *= 0.55
    return Image.fromarray(a.astype(np.uint8))


with tempfile.TemporaryDirectory() as tmp:
    base = room_base(tmp)
ra, rb = build(base, 'tree-a', 'plant-hang-a', 'spot-a'), build(base, 'tree-b', 'plant-hang-b', 'spot-b')

# 下の段：木 a の横枝のアップ（白地）
t = cut['tree-a']; W, H = t.size
z = t.crop((0, int(H * 0.26), int(W * 0.60), int(H * 0.42)))
zb = Image.new('RGB', z.size, (250, 250, 250)); zb.paste(z, (0, 0), z)
gap = 12; sw = ra.width * 2 + gap
zb = fit(zb, w=sw)
sheet = Image.new('RGB', (sw, ra.height + gap + zb.height), 'white')
sheet.paste(ra, (0, 0)); sheet.paste(rb, (ra.width + gap, 0)); sheet.paste(zb, (0, ra.height + gap))
OUT.mkdir(parents=True, exist_ok=True)
sheet.save(OUT / 'compare-parts-room.jpg', quality=88)
print(OUT / 'compare-parts-room.jpg', sheet.size)
