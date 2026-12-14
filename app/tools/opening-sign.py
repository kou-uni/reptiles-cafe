"""開店ムービー（約2.2秒）：Grok の動画を切り出し、地を陽だまりにし、看板を下げてキラキラさせる（grok-pack-11.md S2）。

使い方: uvx -q --from pillow --with numpy python -I app/tools/opening-sign.py <Grok の動画> <看板.png> <出力.mp4> [オプション]
  --scene 0.86   輪の絵の大きさ。1.0 で動画のまま。0.86 で縮めて上へ寄せ、空いた下に大きい看板（輪が画面で切れる動画用）
  --cuts a:b:速さ,…   元の動画のどこを使うか（秒）。まばたき・崩れたコマを避けて選ぶ
  --drop 1.00    看板が下り始める秒。飾りの時刻はみなこれに合わせてずれる
  --exit 1.86    看板が消える秒（3匹が跳んで来る所）
  --board-top 0.80 / --signw 0.80   板の上の端の位置（画面の高さに対する割合）と看板の幅
O2b（輪が画面に収まる動画）: --scene 1 --cuts 2.55:3.0:1,3.0:4.1:1,5.56:6.04:1 --drop 0.55 --exit 1.65 --board-top 0.746
重ね順: 陽だまりの地 → 看板（字・縁の光・鋲）→ 輪の絵（看板は輪の後ろから下がる）→ 閃き・金の粒
数字は motion-craft の物差し：光は一瞬で最大・0.05 秒保って 0.27 秒で消える／止まってから飾りが順に来る／跳ねは看板の1回だけ。
"""
import subprocess, sys, tempfile, pathlib, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parents[1]
FB = str(ROOT / "Resources/Fonts/MPLUSRounded1c-Black.ttf")
FPS = 30
CUTS = [(2.2, 3.0, 1.6), (3.0, 4.5, 1.3), (5.35, 5.90, 1.0)]   # 輪が育つ所を少しゆっくり（計 2.2 秒）
PAPER, HOME, INK = np.array([0xFF, 0xF8, 0xEA]), np.array([0xF4, 0xDD, 0xC0]), (0x2B, 0x1A, 0x12)
PASTEL_TOP, PASTEL_BOT = np.array([202, 230, 252]), np.array([243, 197, 210])
G_TOP, G_BOT = np.array([0xFF, 0xE2, 0x8A]), np.array([0xF0, 0xA8, 0x30])
VEIL = (0xFF, 0xF6, 0xD0)

# 時刻（仕上がりの秒）
DROP_AT, DROP = 1.00, 0.20         # 看板が下りて止まる
LET_AT, STAG, LET = 1.25, 0.03, 0.36
RULE_AT, RULE = 1.45, 0.23
RIM_AT, RIM = 1.50, 0.30
NAIL_AT, NAIL_STAG = 1.62, 0.04
GLINT_AT = 1.70
MOTE_AT, MOTE = 1.70, 0.50
EXIT_AT = 1.86                     # 3匹が跳んで来たら、1コマ縦に伸びて消える
GROW_AT, GROW = 1.80, 0.16         # 輪の絵を元の大きさへ（寄りの絵に余白を出さない）


def bezier(x1, y1, x2, y2):
    def f(x):
        if x <= 0: return 0.0
        if x >= 1: return 1.0
        lo, hi = 0.0, 1.0
        for _ in range(40):
            t = (lo + hi) / 2
            bx = 3 * (1 - t) ** 2 * t * x1 + 3 * (1 - t) * t ** 2 * x2 + t ** 3
            lo, hi = (t, hi) if bx < x else (lo, t)
        t = (lo + hi) / 2
        return 3 * (1 - t) ** 2 * t * y1 + 3 * (1 - t) * t ** 2 * y2 + t ** 3
    return f

reveal = bezier(0.63, 0.37, 0.30, 0.94)
silhouette = bezier(0.16, 1, 0.3, 1)
glintc = bezier(0.52, 0.28, 0.17, 0.48)
ease_in = bezier(0.6, 0, 0.9, 0.4)


def flash(g):
    """光：一瞬で最大、0.05 秒保って 0.27 秒で消える"""
    if g < 0 or g >= 0.32: return 0.0
    return 1.0 if g < 0.05 else 1 - glintc((g - 0.05) / 0.27)


def alpha_mul(im, a):
    if a >= 1: return im
    r, g, b, al = im.split()
    return Image.merge("RGBA", (r, g, b, al.point(lambda p: int(p * max(0.0, a)))))


def soft_dot(R, color=(255, 240, 200), core=True):
    im = Image.new("RGBA", (R * 4, R * 4), color + (0,)); d = ImageDraw.Draw(im)
    d.ellipse((R, R, 3 * R, 3 * R), fill=color + (210,))
    im = im.filter(ImageFilter.GaussianBlur(R * 0.45))
    if core:
        c = Image.new("RGBA", im.size, (255, 255, 255, 0))
        ImageDraw.Draw(c).ellipse((2 * R - R // 4, 2 * R - R // 4, 2 * R + R // 4, 2 * R + R // 4), fill=(255, 255, 255, 255))
        im.alpha_composite(c.filter(ImageFilter.GaussianBlur(max(1, R * 0.08))))
    return im


def build_sign(path, width):
    """切り抜き・横長に・鎖を上へ伸ばして上をぼかす。板と字の部品を返す"""
    a = np.asarray(Image.open(path).convert("RGB")).astype(float); H, W, _ = a.shape
    bg = np.median(np.concatenate([a[:8, :8], a[:8, -8:], a[-8:, :8], a[-8:, -8:]]).reshape(-1, 3), 0)
    al = np.clip((np.sqrt(((a - bg) ** 2).sum(-1)) - 28) / 40, 0, 1)
    rgb = np.clip((a - (1 - al[..., None]) * bg) / np.maximum(al[..., None], 1e-3), 0, 255)
    img = np.dstack([rgb, al * 255])
    rows = np.where((al > 0.5).sum(1) > W * 0.6)[0]; top, bot = int(rows.min()), int(rows.max())
    c0, c1 = top + int((bot - top) * 0.36), top + int((bot - top) * 0.70)
    img = np.concatenate([img[:c0], img[c1:]]); bot -= c1 - c0
    cols = np.where(img[bot - 10, :, 3] > 128)[0]; bl, br = int(cols.min()), int(cols.max())
    # 鎖：上の端の帯（鎖だけの行）を、上へ3回つぎ足す
    strip = img[4:top - 30]
    ext = np.concatenate([strip] * 3 + [img]); off = strip.shape[0] * 3
    top += off; bot += off
    fade = np.clip(np.arange(ext.shape[0]) / (strip.shape[0] * 2.2), 0, 1) ** 1.5
    ext[..., 3] *= fade[:, None]
    S = Image.fromarray(ext.astype("uint8"), "RGBA")
    k = width / (br - bl)
    S = S.resize((int(S.width * k), int(S.height * k)), Image.LANCZOS)
    bl, br, top, bot = bl * k, br * k, top * k, bot * k
    nails = [(bl + (153 - 90) * k * 1.0, top + (253 - 190) * k), (br - (1705 - 1640) * k, top + (253 - 190) * k),
             (bl + (153 - 90) * k, bot - (900 - 818) * k), (br - (1705 - 1640) * k, bot - (900 - 818) * k)]
    return S, (bl, br, top, bot), nails


def letters(S, box):
    bl, br, top, bot = box; bw = br - bl
    f = ImageFont.truetype(FB, int(bw * 0.15)); s = ImageFont.truetype(FB, int(bw * 0.05))
    word = "Reptiles"; tw = f.getlength(word); asc, desc = f.getmetrics()
    cafe = "C A F E"; cw = s.getlength(cafe); sasc, _ = s.getmetrics()
    block = asc + desc * 0.35 + sasc
    y0 = top + (bot - top - block) / 2 - bw * 0.006; x0 = bl + (bw - tw) / 2
    yc = y0 + asc + desc * 0.35
    masks = []
    for i, ch in enumerate(word):
        L = Image.new("L", S.size, 0)
        ImageDraw.Draw(L).text((x0 + f.getlength(word[:i]), y0), ch, font=f, fill=255)
        masks.append(L)
    cafe_m = Image.new("L", S.size, 0); ImageDraw.Draw(cafe_m).text((bl + (bw - cw) / 2, yc), cafe, font=s, fill=255)
    ym = yc + sasc * 0.55
    rules = []
    for sg in (-1, 1):
        inner = bl + bw / 2 + sg * (cw / 2 + bw * 0.02); rules.append((inner, sg, ym))
    t = np.clip((np.arange(S.height)[:, None] - (y0 + asc * 0.15)) / (yc + sasc - y0 - asc * 0.15), 0, 1)
    gold = (G_TOP * (1 - t)[..., None] + G_BOT * t[..., None]).repeat(S.width, 1).reshape(S.height, S.width, 3)
    glint_at = (x0 + f.getlength("R") * 0.30, y0 + asc * 0.40)
    return masks, cafe_m, rules, bw, gold, glint_at, (x0, y0, asc)


def paint(base, mask, gold, bw, veil_a):
    """板に金の字を彫る：彫りの影（下へ少し）・灯の照り返し・金・明るい幕"""
    m = np.asarray(mask).astype(float) / 255
    if m.max() == 0: return base
    sh = np.asarray(mask.filter(ImageFilter.GaussianBlur(bw * 0.003)).transform(
        mask.size, Image.AFFINE, (1, 0, 0, 0, 1, -bw * 0.004))).astype(float) / 255
    glow = np.asarray(mask.filter(ImageFilter.GaussianBlur(bw * 0.018))).astype(float) / 255
    c = base[..., :3]
    c = c * (1 - 0.55 * sh[..., None]) + np.array(INK) * 0.55 * sh[..., None]
    c = c + (np.array([255, 190, 80]) - c) * ((0.22 + 0.5 * veil_a) * glow[..., None])
    c = c * (1 - m[..., None]) + gold * m[..., None]
    c = c * (1 - (m * veil_a)[..., None]) + np.array(VEIL) * (m * veil_a)[..., None]
    base[..., :3] = c
    return base


def main():
    args = sys.argv[1:]
    src, sign_png, out = args[0], args[1], args[2]
    opt = lambda n, d: args[args.index(n) + 1] if n in args else d
    SC = float(opt("--scene", 0.86)); W = int(opt("--width", 720))
    global CUTS, DROP_AT, LET_AT, RULE_AT, RIM_AT, NAIL_AT, GLINT_AT, MOTE_AT, EXIT_AT
    if "--cuts" in args: CUTS = [tuple(map(float, c.split(":"))) for c in opt("--cuts", "").split(",")]
    sh = float(opt("--drop", DROP_AT)) - DROP_AT
    DROP_AT, LET_AT, RULE_AT, RIM_AT, NAIL_AT, GLINT_AT, MOTE_AT = (v + sh for v in (DROP_AT, LET_AT, RULE_AT, RIM_AT, NAIL_AT, GLINT_AT, MOTE_AT))
    EXIT_AT = float(opt("--exit", EXIT_AT + sh))
    tmp = pathlib.Path(tempfile.mkdtemp()); fr = tmp / "in"; fr.mkdir(); fo = tmp / "out"; fo.mkdir()
    parts = ";".join(f"[0:v]trim={a}:{b},setpts=(PTS-STARTPTS)/{s}[p{i}]" for i, (a, b, s) in enumerate(CUTS))
    cat = "".join(f"[p{i}]" for i in range(len(CUTS)))
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", src, "-filter_complex",
                    f"{parts};{cat}concat=n={len(CUTS)}:v=1,fps={FPS},scale={W}:-2:flags=lanczos[v]",
                    "-map", "[v]", str(fr / "%04d.png")], check=True)
    files = sorted(fr.glob("*.png")); H = Image.open(files[0]).height; k = W / 720

    sw = W * float(opt("--signw", 0.80))
    S, box, nails = build_sign(sign_png, sw)
    masks, cafe_m, rules, bw, gold, glint_at, _ = letters(S, box)
    bl, br, top, bot = box
    board_top_y = H * float(opt("--board-top", 0.80))      # 板の上の端の、画面での位置
    sx, sy = (W - S.width) / 2, board_top_y - top
    perim = []                                              # 縁の光の道（板の角丸の長方形を一周）
    r = bw * 0.03
    for u in np.linspace(0, 1, 400):
        L = 2 * (br - bl) + 2 * (bot - top); d = u * L
        if d < br - bl: perim.append((bl + d, top))
        elif d < br - bl + bot - top: perim.append((br, top + d - (br - bl)))
        elif d < 2 * (br - bl) + bot - top: perim.append((br - (d - (br - bl) - (bot - top)), bot))
        else: perim.append((bl, bot - (d - 2 * (br - bl) - (bot - top))))
    rnd = random.Random(7)
    motes = [(rnd.uniform(bl + bw * 0.08, br - bw * 0.08), rnd.uniform(0, 0.12), rnd.uniform(40, 80) * k,
              rnd.uniform(6, 10) * k, rnd.uniform(-14, 14) * k) for _ in range(10)]
    tt = np.linspace(0, 1, H)[:, None, None]
    exp = PASTEL_TOP * (1 - tt) + PASTEL_BOT * tt
    ground = (PAPER * (1 - tt) + HOME * tt).repeat(W, 1).astype("uint8")
    spark = soft_dot(int(26 * k)); small = soft_dot(int(9 * k)); nail_d = soft_dot(int(12 * k))

    for fi, f in enumerate(files):
        t = fi / FPS
        a = np.asarray(Image.open(f).convert("RGB")).astype(float)
        m = np.clip(1 - (np.sqrt(((a - exp) ** 2).sum(-1)) - 34) / 30, 0, 1)   # 輪の光が地と混ざった薄い縁も拾う
        scene = Image.fromarray(np.dstack([a, (1 - m) * 255]).astype("uint8"), "RGBA")
        g = ease_in((t - GROW_AT) / GROW) if SC < 1 else 1
        sc = SC + (1 - SC) * g; top_off = (0.045 * (1 - g)) if SC < 1 else 0
        if sc < 1:   # 切れた端をやわらかく（輪が画面に収まる新しい動画なら要らない）
            sa = np.asarray(scene).astype(float); ramp = np.clip(np.arange(W) / (24 * k), 0, 1)
            ramp = np.minimum(ramp, ramp[::-1]); sa[..., 3] *= ramp[None, :]
            scene = Image.fromarray(sa.astype("uint8"), "RGBA")
        canvas = Image.fromarray(ground.copy()).convert("RGBA")

        # 看板
        over = []
        if t < EXIT_AT + 1 / FPS and t >= DROP_AT:
            u = silhouette((t - DROP_AT) / DROP)
            board = np.asarray(S).astype(float).copy()
            for i, mk in enumerate(masks):
                lu = (t - (LET_AT + i * STAG)) / LET
                if lu < 0: continue
                board = paint(board, mk, gold, bw, 1 - reveal(lu))
                ps = t - (LET_AT + i * STAG)   # 灯った字の上に光の粒
                fa = flash(ps)
                if fa > 0:
                    bb = mk.getbbox(); over.append((alpha_mul(small, fa), (bb[0] + bb[2]) / 2, bb[1]))
            ru = silhouette((t - RULE_AT) / RULE)
            if ru > 0:
                rm = Image.new("L", S.size, 0); d = ImageDraw.Draw(rm)
                for inner, sg, ym in rules:
                    xa, xb = sorted((inner, inner + sg * bw * 0.09 * ru))
                    d.rounded_rectangle((xa, ym - bw * 0.0035, xb, ym + bw * 0.0035), radius=3, fill=255)
                board = paint(board, rm, gold, bw, 0)
                cu = (t - RULE_AT) / 0.36
                board = paint(board, cafe_m, gold, bw, 1 - reveal(cu))
            sign = Image.fromarray(board.clip(0, 255).astype("uint8"), "RGBA")
            # 縁の光：一周 0.30 秒、頭は明るく尾は消える
            ru = (t - RIM_AT) / RIM
            if 0 <= ru < 1.15:
                rl = Image.new("RGBA", S.size, (255, 236, 170, 0)); d = ImageDraw.Draw(rl)
                head = int(min(ru, 1) * 399)
                for j in range(max(0, head - 60), head + 1):
                    aa = int(255 * (1 - (head - j) / 60) * (1 if ru < 1 else max(0, 1 - (ru - 1) / 0.15)))
                    x, y = perim[j]; d.ellipse((x - 8 * k, y - 8 * k, x + 8 * k, y + 8 * k), fill=(255, 244, 200, aa))
                rl = rl.filter(ImageFilter.GaussianBlur(4 * k)); sign.alpha_composite(rl); sign.alpha_composite(rl)
            # 着地：止まった1コマだけ 1.06 倍
            landed = t >= DROP_AT + DROP
            pop = 1.06 if landed and t < DROP_AT + DROP + 1 / FPS else 1.0
            dy = (1 - u) * -140 * k
            if pop != 1:
                sign = sign.resize((int(S.width * pop), int(S.height * pop)), Image.LANCZOS)
            alpha = min(1, (t - DROP_AT) / 0.08)
            if t >= EXIT_AT:   # 退場：1コマ縦に伸びて薄く
                bb = sign.getbbox(); sign = sign.resize((int(S.width * 0.94), int(S.height * 1.2))); alpha = 0.45
            canvas.alpha_composite(alpha_mul(sign, alpha), (int(sx - (sign.width - S.width) / 2), int(sy + dy - (sign.height - S.height) / 2)))
            # 鋲：順に光る
            for i, (nx, ny) in enumerate(nails):
                fa = flash(t - (NAIL_AT + i * NAIL_STAG))
                if fa > 0 and t < EXIT_AT: over.append((alpha_mul(nail_d, fa), nx, ny))
            fa = flash(t - GLINT_AT)
            if fa > 0 and t < EXIT_AT: over.append((alpha_mul(spark, fa), glint_at[0], glint_at[1]))
        sn = scene.resize((int(W * sc), int(H * sc)), Image.LANCZOS) if sc != 1 else scene
        canvas.alpha_composite(sn, (int((W - sn.width) / 2), int(H * top_off)))
        # 金の粒：看板の上の端から立ちのぼる
        mt = t - MOTE_AT
        for (mx, delay, rise, rad, drift) in motes:
            p = (mt - delay) / MOTE
            if 0 <= p < 1:
                aa = (1 - p) ** 1.4; yy = top - rise * silhouette(p)
                over.append((alpha_mul(soft_dot(max(2, int(rad)), (255, 222, 130), core=True), aa), mx + drift * p, yy))
        for im, x, y in over:
            canvas.alpha_composite(im, (int(sx + x - im.width / 2), int(sy + y - im.height / 2)))
        canvas.convert("RGB").save(fo / f"{fi:04d}.png")

    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-framerate", str(FPS), "-i", str(fo / "%04d.png"),
                    "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18", "-movflags", "+faststart", out], check=True)
    print("書いた", out, f"{W}x{H}", f"{len(files) / FPS:.2f}秒", "コマ置き場", fo)


if __name__ == "__main__":
    main()
