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
import json, subprocess, sys, tempfile
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as ndi

R = Path(__file__).resolve().parents[2]
PARTS = R / 'art/grok/pack9/parts'
APP = R / 'app/Resources/Video'
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 and not sys.argv[1].startswith("--") else R / 'art/grok/pack9'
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


NIGHT_K = np.array([0.30, 0.33, 0.50])    # 夜の部屋の色：暗く、青へ（窓の外の夜景は make-night.py の絵をそのまま）
NIGHT_LIFT = np.array([6, 6, 16])


def night_grade(im):
    """部屋の中の物を夜の色にする。形は変えない（Grok に夜を描かせない。12/13）。"""
    a = np.asarray(im).astype(float)
    a[..., :3] = a[..., :3] * NIGHT_K + NIGHT_LIFT
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def lamp_off(im):
    """B2：バスクライトの消灯。笠の中の橙と電球の光を、灯っていないガラスと暗い内側にする。"""
    a = np.asarray(im).astype(float); rgb = a[..., :3] / 255
    mx, mn = rgb.max(-1), rgb.min(-1); sat = (mx - mn) / (mx + 1e-6); L = rgb @ [0.299, 0.587, 0.114]
    glow = ((mx > 0.55) & ((sat > 0.25) | (L > 0.75))).astype(float)
    glow = np.asarray(Image.fromarray((glow * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))) / 255
    off = (0.10 + 0.32 * L)[..., None] * np.array([1.0, 0.97, 0.92]) * 255   # 消えた電球は、くすんだ乳白
    a[..., :3] = a[..., :3] * (1 - glow[..., None]) + off * glow[..., None]
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def spot_off(im):
    """S2：スポットの消灯。明るい光の面（レンズ）だけを暗いガラスにする。"""
    a = np.asarray(im).astype(float); L = a[..., :3] @ [0.299, 0.587, 0.114] / 255
    m = np.clip((L - 0.55) / 0.2, 0, 1)[..., None]
    a[..., :3] = a[..., :3] * (1 - m) + (40 + 50 * L[..., None]) * m
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def fit(im, w=None, h=None):
    s = (w / im.width) if w else (h / im.height)
    return im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)


def actor(sp, h):
    a = Image.open(APP / f'actor-{sp}-idle.png').convert('RGBA')
    return fit(a.crop(a.getchannel('A').getbbox()), h=h)


def room_base(tmp, view='view-1-ny-d.jpg'):
    out = Path(tmp) / f'room-{view}'
    subprocess.run([sys.executable, '-I', str(R / 'app/tools/compose-view.py'),
                    str(R / 'art/grok/pack9/frame-3.jpg'), str(R / 'art/grok/pack9' / view), str(out),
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


def body_bottom(im, frac=0.5):
    """鉢の底の高さ（上から）。垂れたつるは細いので、幅が最大の frac 以上ある最後の行を底とみなす。"""
    w = (np.asarray(im.getchannel('A')) > 100).sum(1)
    return int(np.where(w >= w.max() * frac)[0].max()) + 1


def top_anchor(im):
    """吊るすものの、いちばん上の不透明の点の x（コード・軸を天井まで伸ばす起点）。"""
    a = np.asarray(im.getchannel('A')) > 100; y = int(np.argmax(a.any(1)))
    xs = np.where(a[y])[0]; return float(xs.mean()), y


# 部品ごとの深さ（1 = 窓の外、0 = カウンターの手前の縁。ずれ 0 は Parallax.z0 = 0.3）。3匹は乗っている物と同じ深さ
DEPTH = {'view': 0.86, 'wall': 0.78, 'shelf': 0.74, 'hang': 0.62, 'branch': 0.55, 'monstera': 0.5, 'spot': 0.45,
         'shelter': 0.36, 'stage': 0.3, 'lamp': 0.3, 'aloe': 0.04}
COUNTER = (1160, 1310, 0.62)   # カウンターの天板：奥の縁の y・手前の縁の y・奥の縁の深さ（frame-3 で測った）


def base_depth(window):
    """部屋の深さ：窓の外＝1、壁と棚＝wall、カウンターの天板は奥から手前へ平らに下がる面、その下（天板の前の面）は 0。"""
    H, W = window.shape; y = np.arange(H, dtype=np.float32)[:, None]
    y0, y1, v0 = COUNTER
    D = np.where(y >= y0, v0 * np.clip((y1 - y) / (y1 - y0), 0, 1), DEPTH['wall']) * np.ones((1, W), np.float32)
    return np.where(window > 0.5, DEPTH['view'], D).astype(np.float32)


def build(base, hang_name, spot_name, actors=True, night=False, depth=None):
    """部屋に部品を置いた板（切らない、1008×1792）と、3匹の居場所（板の比）を返す。
    actors=False はアプリの板（3匹はアプリが動画で重ねる）。night=True は消灯（B2・S2）と夜の色。"""
    P = base.copy(); d = ImageDraw.Draw(P); spots = {}
    BK = base.copy()   # 奥の板：部屋と接地の影だけ（部品なし）
    # 部品の層（描いた順。深さが同じなら続けて1枚）。アプリは奥の板の上に、層を深さぶんずらして描いた順に重ねる。
    # 12/14 本人「ジャイロでずらすと、左下の観葉植物の後ろ側が変」：後ろを部品なしの板で埋めると、アロエの後ろの台が消えた。層なら後ろの台が見える
    LAY = []
    def lay(v):
        if not LAY or LAY[-1][0] != v: LAY.append([v, Image.new('RGBA', P.size, (0, 0, 0, 0))])
        return LAY[-1][1]
    def comp(im, xy, v):
        P.alpha_composite(im, xy); lay(v).alpha_composite(im, xy)
    def line(pts, fill, width, v):
        d.line(pts, fill=fill, width=width); ImageDraw.Draw(lay(v)).line(pts, fill=fill, width=width)
    # 奥行き（1 = 窓の外、0 = カウンターの手前の縁）。部品ごとに1つの深さで塗る（12/14 本人「ジャイロで背景が歪む。窓のフレームとか、上のライトとか」：
    # 推定した深さはなめらかで、まっすぐな物（窓枠・コード・灯具の軸）が深さの坂をまたいで曲がった。物ごとに平らな深さなら、物は形のまま動く）
    D = depth.copy() if depth is not None else np.zeros(P.size[::-1], np.float32)
    def stamp(im, x0, y0, v):
        a = np.asarray(im.getchannel('A')) > 128; H, W = D.shape
        ys, xs = slice(max(0, y0), min(H, y0 + a.shape[0])), slice(max(0, x0), min(W, x0 + a.shape[1]))
        sub = a[ys.start - y0:ys.stop - y0, xs.start - x0:xs.stop - x0]; D[ys, xs][sub] = v
    def stamp_line(x, y0, y1, w, v):
        D[max(0, int(y0)):int(y1) + 1, max(0, int(x - w / 2 - 1)):int(x + w / 2 + 2)] = v
    g = night_grade if night else (lambda im: im)
    S = Image.new('L', P.size, 0); sd = ImageDraw.Draw(S)   # 接地の影（あとでぼかして、物の下に敷く）
    def shadow(cx, y, w, h, v):
        sd.ellipse((cx - w / 2, y - h / 2, cx + w / 2, y + h / 2), fill=v)
    def flush_shadow(blur):
        nonlocal S, sd
        m = np.asarray(S.filter(ImageFilter.GaussianBlur(blur))).astype(float) / 255
        for T in (P, BK):
            a = np.asarray(T).astype(float); a[..., :3] *= (1 - 0.55 * m[..., None])
            T.paste(Image.fromarray(a.clip(0, 255).astype(np.uint8)))
        S = Image.new('L', P.size, 0); sd = ImageDraw.Draw(S)
    def ceiling(im, x0, y0, width=3, v=0.45):
        """吊るすものの上端から、天井（絵の上の外）までコードを伸ばす。"""
        ax, ay = top_anchor(im); line([(x0 + ax, 0), (x0 + ax, y0 + ay + 2)], (22, 22, 24, 255), width, v)
        stamp_line(x0 + ax, 0, y0 + ay + 2, width, v)
    def put(im, cx, foot, v):
        x0, y0 = round(cx - im.width / 2), round(foot - im.height); comp(g(im), (x0, y0), v); stamp(im, x0, y0, v)
    def hang(im, cx, top, v):
        x0, y0 = round(cx - im.width / 2), round(top); comp(g(im), (x0, y0), v); stamp(im, x0, y0, v)
    # 奥から：棚の上の鉢（おぼろの後ろは棚の濃い木のまま空ける）
    # 12/14 本人：下の段の2鉢（shade-1・dry-2）と窓の隅のサボテン（dry-1）は外す
    # 棚の板（上の面 y582。目の高さ y860 より上なので、板の上の面は見えない）に、鉢の底を合わせる（垂れたつるは板の前に下がる）
    pot = fit(cut['plant-shade-2'], h=150); comp(g(pot), (round(790 - pot.width / 2), 584 - body_bottom(pot)), DEPTH['shelf']); stamp(pot, round(790 - pot.width / 2), 584 - body_bottom(pot), DEPTH['shelf'])
    # カウンターの奥の右端のモンステラは外した（12/15 本人「その後ろにある観葉植物をなくす」。12/14 に 430 へ大きくしたもの）
    # 止まり木（おぼろ）：横枝だけの棒。左の先 TIP から、右の切り口 EDGE（見える範囲 837 の外）まで
    # 3匹は 12/13 の仮置きの 1.3 倍（本人「キャラクターを今の1.3倍に。小さい」）。台・枝・シェルター・ライトもそれに合わせた
    # 12/14 本人「枝をもう少し上に、そして太く」→ 2回目「太くしすぎてぼやける。最初とのあいだ」：BY 835→785、太さ ×1.3（縦だけ伸ばす）
    TIP, EDGE, CX, BY, THICK = 520, 850, 690, 785, 1.3
    br = fit(stick(cut['tree-b']), w=EDGE - TIP); br = br.resize((br.width, round(br.height * THICK)), Image.LANCZOS)
    al = np.asarray(br.getchannel('A')) > 60
    top = int(np.median([np.argmax(al[:, c]) for c in range(CX - TIP - 50, CX - TIP + 50)]))
    comp(g(br), (TIP, BY - top), DEPTH['branch']); stamp(br, TIP, BY - top, DEPTH['branch'])
    # ステージ（とろび）とシェルター（かすれ）：入口が、かすれの背中に来る大きさ
    # 12/14 本人「シェルターをもっと右に、もう少しだけ小さく（右が見切れてもOK）」「フトアゴがもう少しだけ上に」
    # 12/14 3回目（本人「ここ明らかにおかしい」）：かすれの後ろ足がシェルターの縁に乗り、しっぽがドームに乗っていた。
    # 足元の y が奥行き。かすれ（1248）をシェルターの底（1212）より手前に置く。シェルターは返さない（入口は真ん中、つやは左＝窓の側）。
    # とろびの台は 320→290：バスクライトのコードがエンパイア・ステートの尖塔に重なって1本に見えていた
    SX, LEO, SY = 290, 590, 1240   # とろびの台の真ん中、かすれの真ん中、台の下端
    # 12/15 かすれを上げた（名札が記録の盆に隠れた）。足元 1248→1203 がシェルターの底より奥になり、乗って見えた。
    # 本人「シェルターをもう少し右側に」：右へ寄せ、底も少し奥へ（かすれの足元より奥のまま）
    # 12/15 2回目 本人「かすれが後ろの本棚と被っている。もう少し下に」「シェルターをもっと右に」：足元 1203→1220、シェルター 820→860
    SHX, SHY = 860, 1190           # シェルターの真ん中と底
    st = fit(cut['stage'], w=450); sh = fit(cut['shelter'], w=340)
    shadow(SX, SY - 6, 470, 34, 200); shadow(SHX, SHY - 4, 350, 30, 210); flush_shadow(9)
    put(sh, SHX, SHY, DEPTH['shelter']); put(st, SX, SY, DEPTH['stage'])
    shadow(190, 1286, 120, 16, 180); flush_shadow(5)
    put(fit(cut['plant-dry-3'], h=105), 190, 1288, DEPTH['aloe'])
    # 3匹
    # 足を枝に少し沈める（12/14 本人「浮いてる」。縁に乗せるだけだと浮いて見える）
    foot = SY - st.height + st.height * 0.36; bd = actor('bearded', 260); lp = actor('leopard', 230)
    if actors:   # 3匹の足元の影。アプリの板では描かない（アプリが役者の下に影を描く）
        shadow(CX, BY + 22, 230, 18, 150); shadow(SX, foot - 4, 250, 26, 190); shadow(LEO + 10, 1216, 250, 26, 210); flush_shadow(6)
    cr = actor('crested', 260)
    spots = {'crested': (CX, BY + 30, cr.height), 'bearded': (SX, foot, bd.height), 'leopard': (LEO, 1220, lp.height)}
    if actors:
        raw = lambda im, cx, f: P.alpha_composite(im, (round(cx - im.width / 2), round(f - im.height)))   # 3匹は夜の色にしない（アプリも役者は塗らない）
        raw(cr, CX, BY + 30)
        raw(bd, SX, foot)
    # かすれはシェルターの前で、左上へ（12/14 本人「端っこに追いやらない。レオパが目立ってない」）
    if actors: raw(lp, LEO, 1220)
    # 上から下がるもの：バスクライト（とろびの頭の少し上。コードを上まで伸ばす）、スポット3灯、吊るす鉢
    lamp = fit(cut['lamp-on'], w=195)
    if night: lamp = lamp_off(lamp)
    top = foot - bd.height - 95 - lamp.height; LX = SX
    cxs = np.where((np.asarray(lamp.getchannel('A'))[:6] > 100).any(0))[0]
    if cxs.size:
        cx = LX - lamp.width / 2 + cxs.mean()
        line([(cx, 0), (cx, top + 3)], (20, 20, 22, 255), max(2, cxs.size // 2), DEPTH['lamp'])
        stamp_line(cx, 0, top + 3, max(2, cxs.size // 2), DEPTH['lamp'])
    hang(lamp, LX, top, DEPTH['lamp'])
    # 12/14 本人「スポットは上が見切れていいから、もう少し上に。もっと大きく」：h 115→175、上端 350→250
    # 3回目：灯具の上の軸が宙で切れていたので、天井（絵の上の外）まで伸ばす
    sp = fit(cut[spot_name], h=175)
    if night: sp = spot_off(sp)
    for x in (230, 520, 770):
        x0 = round(x - sp.width / 2); ceiling(sp, x0, 250, width=8, v=DEPTH['spot']); hang(sp, x, 250, DEPTH['spot'])
    # 吊るす鉢：左上（ライトとかぶる）は 12/14 本人の指示で外し、右の1つだけ。吊り紐も天井まで伸ばす
    hp = fit(cut[f'{hang_name}-2'], h=260); x0 = round(640 - hp.width / 2); ceiling(hp, x0, 280, width=2, v=DEPTH['hang']); hang(hp, 640, 280, DEPTH['hang'])
    build.back = BK.convert('RGB'); build.layers = LAY
    return P.convert('RGB'), spots, D


def atlas(layers, part, pad=48):
    """部品の層を縦に詰めた1枚（stage-<時>-layers.png）と、その表（-layers.json：板の中の位置・atlas の中の位置・深さ。描く順）。
    透明な所の色は、いちばん近い物の色で埋める（ぼかしたときに縁が黒くにじまない）。"""
    from scipy.ndimage import distance_transform_edt
    crops = []
    for v, im in layers:
        bb = im.getchannel('A').getbbox()
        if not bb: continue
        x0, y0, x1, y1 = bb; x0, y0 = max(0, x0 - pad), max(0, y0 - pad)
        c = np.asarray(im.crop((x0, y0, x1 + pad, y1 + pad))).copy()
        _, (iy, ix) = distance_transform_edt(c[..., 3] == 0, return_indices=True); c[..., :3] = c[iy, ix, :3]
        crops.append((v, x0, y0, c))
    W = max(c.shape[1] for *_, c in crops); H = sum(c.shape[0] for *_, c in crops)
    A = np.zeros((H, W, 4), np.uint8); rows = []; y = 0; PW, PH = layers[0][1].size
    for v, x0, y0, c in crops:
        h, w = c.shape[:2]; A[y:y + h, :w] = c
        rows.append({'depth': v, 'plate': [x0 / PW, y0 / PH, w / PW, h / PH], 'atlas': [0, y / H, w / W, h / H]}); y += h
    Image.fromarray(A).save(R / f'app/Resources/Depth/stage-{part}-layers.png', optimize=True)
    (R / f'app/Resources/Depth/stage-{part}-layers.json').write_text(json.dumps(rows))
    print(part, 'layers', len(rows), 'atlas', W, 'x', H)


def preview(P):
    """アプリで見える範囲で切り、上の見出しの帯を暗くする。"""
    a = np.asarray(P.crop(CROP)).astype(float); a[:HEADER] *= 0.55
    return Image.fromarray(a.astype(np.uint8))


def night_room(day, nightview, mask=None):
    """R2：夜の部屋。窓の外は夜景（make-night.py）、部屋の中は昼の部屋を夜の色に。窓は2枚の差で見分ける（mask を渡せばそれを使う）。"""
    a, n = np.asarray(day.convert('RGB')).astype(float), np.asarray(nightview.convert('RGB')).astype(float)
    if mask is None:
        m = (np.abs(a - n).sum(-1) > 40).astype(np.uint8) * 255
        m = Image.fromarray(m).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5)).filter(ImageFilter.GaussianBlur(1.5))
        m = (np.asarray(m).astype(float) / 255)[..., None]
    else:
        m = mask[..., None]
    room = np.asarray(night_grade(day.convert('RGBA')).convert('RGB')).astype(float)
    return Image.fromarray((room * (1 - m) + n * m).clip(0, 255).astype(np.uint8)).convert('RGBA'), m[..., 0]


# 窓の外（12/14 本人「背景を設定画面から変更できるように」）。昼の絵と、夜の絵（make-night.py）。アプリの Stage.View と同じ名前
VIEWS = {'ny': ('view-1-ny-d.jpg', 'view-1-ny-night.jpg'),
         'hawaii': ('view-3-hawaii-d.jpg', 'view-3-hawaii-night.jpg'),
         'greece': ('view-4-greece-c.jpg', 'view-4-greece-night.jpg')}
with tempfile.TemporaryDirectory() as tmp:
    rooms = {k: (room_base(tmp, d), room_base(tmp, n)) for k, (d, n) in VIEWS.items()}
base = rooms['ny'][0]
base_n, window = night_room(base, rooms['ny'][1])
D0 = base_depth(window)
OUT.mkdir(parents=True, exist_ok=True)
day, spots, _ = build(base, 'plant-hang-a', 'spot-a')
preview(day).save(OUT / 'preview-parts-room.jpg', quality=90)
print(OUT / 'preview-parts-room.jpg')


def imageset(name, im, quality=90):
    d = R / f'app/Resources/Assets.xcassets/{name}.imageset'; d.mkdir(exist_ok=True)
    im.save(d / f'{name}.jpg', quality=quality)
    (d / 'Contents.json').write_text(json.dumps({'images': [{'filename': f'{name}.jpg', 'idiom': 'universal'}],
                                                 'info': {'author': 'xcode', 'version': 1}}, indent=2))


if '--stage' in sys.argv:   # アプリの板（3匹なし）を Assets に書き、居場所を板の比で出す（CafeStage.swift の Stage.spot へ）
    nt, _, _ = build(base_n, 'plant-hang-a', 'spot-a', night=True)
    preview(nt).save(OUT / 'preview-parts-room-night.jpg', quality=90)
    for v, (bd, bn) in rooms.items():
        # 夜の窓は、どの景色でも同じ窓の形（ニューヨークの昼と夜の差で見分けた形）を使う。景色ごとの差だと、暗い海が窓から漏れる
        bn = night_room(bd, bn, window)[0]
        for part, b in (('day', bd), ('night', bn)):
            im, _, D = build(b, 'plant-hang-a', 'spot-a', actors=False, night=part == 'night', depth=D0)
            imageset(f'stage-{v}-{part}', im)
            # 奥の板（部屋と接地の影。部品なし）。景色ごとに1枚。部品の層と深さは景色によらない
            build.back.save(R / f'app/Resources/Depth/stage-{v}-{part}-back.jpg', quality=88)
            if v == 'ny':
                # 深さの絵：半分の大きさ。手前（小さい値）を1画素太らせる（stage-depth.py --feet が読む）
                dm = Image.fromarray((D * 255).clip(0, 255).astype(np.uint8)).resize((504, 896), Image.BOX)
                dm.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.7)).save(R / f'app/Resources/Depth/stage-{part}-depth.png', optimize=True)
                atlas(build.layers, part)
                Image.fromarray((D0 * 255).astype(np.uint8)).resize((504, 896), Image.BOX).save(R / f'app/Resources/Depth/stage-{part}-backdepth.png', optimize=True)
            # 設定の見本：3匹のいる昼の店を、アプリで見える範囲で（夜の見本は暗くて見分けられなかった。うしろの店が本物の夜を見せる）
            if part == 'day':
                full, _, _ = build(b, 'plant-hang-a', 'spot-a')
                th = full.crop(CROP); imageset(f'window-{v}', th.resize((360, round(360 * th.height / th.width)), Image.LANCZOS), 85)
    W, H = base.size
    for k, (x, f, h) in spots.items():
        print(f'{k}: x {x / W:.4f} foot {f / H:.4f} height {h / H:.4f}')
