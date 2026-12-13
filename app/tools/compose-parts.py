"""パック9のパーツを部屋に仮置きして並べる（12/13。置き場所はまだ仮）。

Grok が1枚ずつ描いたパーツ（art/grok/pack9/parts/grok-*.jpg）の背景（マゼンタ／緑）を抜き、
昼のニューヨークを窓にはめた部屋（frame-3 + view-1-ny-d、compose-view.py の --fit 140,348,564,1143）へ
3匹といっしょに置く。アプリで見える範囲（140,192,837,1285）で切り、上の見出しの帯は暗くする。

おぼろの止まり木は、W1 の木 b から横枝だけを切り出した棒（12/13 本人「部屋の奥の方から伸びてきている棒」
「根元なしでいい」）。切り口は見える範囲の右の外に置く。吊り鉢とスポットは a。
本人の指示（12/13）で3つ塗り替える：バスクライトの笠を黒に、シェルターを少し暗く（×0.78）、
窓の真ん中の桟を無くす（frame-3 = frame-2 の桟を open-sash.py で窓ガラスにしたもの）。
（木 a・b を鉢ごと置いて並べた前の版 compare-parts-room.jpg は、コミット 0a99948 のこの道具で作った）

  uv run -q --with numpy --with pillow --with scipy python -I app/tools/compose-parts.py [出力先]

出力先（既定 art/grok/pack9）に preview-parts-room.jpg を書く。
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


def lamp_black(im):
    """バスクライトの笠（赤橙）を、つやのある黒にする。明るさの濃淡は残す。中の光と電球はそのまま。"""
    a = np.asarray(im).astype(float); rgb = a[..., :3] / 255
    mx, mn = rgb.max(-1), rgb.min(-1); sat = (mx - mn) / (mx + 1e-6)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    hue = np.degrees(np.arctan2(np.sqrt(3) * (g - b), 2 * r - g - b)) % 360
    shade = ((hue < 26) | (hue > 345)) & (sat > 0.35) & (mx > 0.1)
    L = (0.299 * r + 0.587 * g + 0.114 * b) * 255
    v = 0.05 + 0.40 * np.clip((L - 40) / 130, 0, 1) ** 1.6
    a[..., :3] = np.where(shade[..., None], (v[..., None] * np.array([0.95, 0.97, 1.05]) * 255).clip(0, 255), a[..., :3])
    return Image.fromarray(a.astype(np.uint8))


def darker(im, k):
    a = np.asarray(im).astype(float); a[..., :3] *= k
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


cut['lamp-on'] = lamp_black(cut['lamp-on'])
cut['shelter'] = darker(cut['shelter'], 0.78)


def fit(im, w=None, h=None):
    s = (w / im.width) if w else (h / im.height)
    return im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)


def actor(sp, h):
    a = Image.open(APP / f'actor-{sp}-idle.png').convert('RGBA')
    return fit(a.crop(a.getchannel('A').getbbox()), h=h)


def room_base(tmp):
    out = Path(tmp) / 'room-ny-day.jpg'
    subprocess.run([sys.executable, '-I', str(R / 'app/tools/compose-view.py'),
                    str(R / 'art/grok/pack9/frame-3.jpg'), str(R / 'art/grok/pack9/view-1-ny-d.jpg'), str(out),
                    '--fit', '140,348,564,1143'], check=True, stdout=subprocess.DEVNULL)
    return Image.open(out).convert('RGBA')


def stick(t, x1=0.25, y0=0.22, y1=0.42):
    """木の横枝だけを切り出す。葉が始まる手前（幅の x1）までの、いちばん大きな塊。"""
    W, H = t.size; a = np.asarray(t).copy()
    win = np.zeros(a.shape[:2], bool); win[int(H * y0):int(H * y1), :int(W * x1)] = True
    al = (a[..., 3] > 20) & win
    lab, n = ndi.label(al); big = 1 + int(np.argmax(ndi.sum(al, lab, range(1, n + 1))))
    a[..., 3] = np.where(ndi.binary_dilation(lab == big, iterations=2) & win, a[..., 3], 0)
    im = Image.fromarray(a); return im.crop(im.getchannel('A').getbbox())


def build(base, hang_name, spot_name):
    P = base.copy(); d = ImageDraw.Draw(P)
    put = lambda im, cx, foot: P.alpha_composite(im, (round(cx - im.width / 2), round(foot - im.height)))
    hang = lambda im, cx, top: P.alpha_composite(im, (round(cx - im.width / 2), round(top)))
    # 奥から：棚の上の鉢（おぼろの後ろは棚の濃い木のまま空ける）
    # 12/14 本人：下の段の2鉢（shade-1・dry-2）と窓の隅のサボテン（dry-1）は外す
    put(fit(cut['plant-shade-2'], h=150), 790, 590)
    # カウンターの奥：右端のモンステラ（12/14 本人「もう少し大きく」330→430）
    put(fit(cut['plant-shade-3'], h=430), 815, 1225)
    # 止まり木（おぼろ）：横枝だけの棒。左の先 TIP から、右の切り口 EDGE（見える範囲 837 の外）まで
    # 3匹は 12/13 の仮置きの 1.3 倍（本人「キャラクターを今の1.3倍に。小さい」）。台・枝・シェルター・ライトもそれに合わせた
    # 12/14 本人「枝をもう少し上に、そして太く」→ 2回目「太くしすぎてぼやける。最初とのあいだ」：BY 835→785、太さ ×1.3（縦だけ伸ばす）
    TIP, EDGE, CX, BY, THICK = 520, 850, 690, 785, 1.3
    br = fit(stick(cut['tree-b']), w=EDGE - TIP); br = br.resize((br.width, round(br.height * THICK)), Image.LANCZOS)
    al = np.asarray(br.getchannel('A')) > 60
    top = int(np.median([np.argmax(al[:, c]) for c in range(CX - TIP - 50, CX - TIP + 50)]))
    P.alpha_composite(br, (TIP, BY - top))
    # ステージ（とろび）とシェルター（かすれ）：入口が、かすれの背中に来る大きさ
    # 12/14 本人「シェルターをもっと右に、もう少しだけ小さく（右が見切れてもOK）」「フトアゴがもう少しだけ上に」
    SX, LEO, SY = 320, 615, 1240   # とろびの台の真ん中、かすれの真ん中、台の下端
    st = fit(cut['stage'], w=450); put(st, SX, SY)
    put(fit(cut['shelter'], w=340), 765, 1268)
    put(fit(cut['plant-dry-3'], h=105), 190, 1288)
    # 3匹
    # 足を枝に少し沈める（12/14 本人「浮いてる」。縁に乗せるだけだと浮いて見える）
    put(actor('crested', 260), CX, BY + 30)
    foot = SY - st.height + st.height * 0.36; bd = actor('bearded', 260)
    put(bd, SX, foot)
    # かすれはシェルターの前で、左上へ（12/14 本人「端っこに追いやらない。レオパが目立ってない」）
    put(actor('leopard', 230), LEO, 1240)
    # 上から下がるもの：バスクライト（とろびの頭の少し上。コードを上まで伸ばす）、スポット3灯、吊るす鉢
    lamp = fit(cut['lamp-on'], w=195); top = foot - bd.height - 95 - lamp.height; LX = SX
    cxs = np.where((np.asarray(lamp.getchannel('A'))[:6] > 100).any(0))[0]
    if cxs.size:
        cx = LX - lamp.width / 2 + cxs.mean()
        d.line([(cx, 0), (cx, top + 3)], fill=(20, 20, 22, 255), width=max(2, cxs.size // 2))
    hang(lamp, LX, top)
    # 12/14 本人「スポットは上が見切れていいから、もう少し上に。もっと大きく」：h 115→175、上端 350→250
    sp = fit(cut[spot_name], h=175)
    for x in (230, 520, 770): hang(sp, x, 250)
    # 吊るす鉢：左上（ライトとかぶる）は 12/14 本人の指示で外し、右の1つだけ
    hang(fit(cut[f'{hang_name}-2'], h=260), 640, 280)
    a = np.asarray(P.convert('RGB').crop(CROP)).astype(float); a[:HEADER] *= 0.55
    return Image.fromarray(a.astype(np.uint8))


with tempfile.TemporaryDirectory() as tmp:
    base = room_base(tmp)
OUT.mkdir(parents=True, exist_ok=True)
build(base, 'plant-hang-a', 'spot-a').save(OUT / 'preview-parts-room.jpg', quality=90)
print(OUT / 'preview-parts-room.jpg')
