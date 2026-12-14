"""開店ムービー（約2秒）を、Grok の動画から切り出し、店の名前を焼き込む。

使い方（uvx で PIL を借りる。ffmpeg が要る）:
  uvx -q --from pillow python -I app/tools/opening-title.py <Grok の動画> <出力.mp4> [--width 1080]

名前の出し方（docs/design/grok-pack-11.md「名前」）:
  店の看板に灯がともる。文字は動かさない。1字ずつ左から、白く光った字が 0.36 秒で引いて色になる。
  止まりかけたら金の罫が中央から左右へ伸び、間の CAFE が同じように灯る。止まって 0.2 秒で閃きが1つ。
  3匹が跳んで来たら、1コマの横の筋で退場する。数字は motion-craft の物差し（reveal の曲線・閃き・筋）。
"""
import subprocess, sys, tempfile, pathlib
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parents[1]
FONT_BLACK = ROOT / "Resources/Fonts/MPLUSRounded1c-Black.ttf"
FONT_XB = ROOT / "Resources/Fonts/MPLUSRounded1c-ExtraBold.ttf"
FPS = 30

# 元の動画のどこを、どの速さで使うか（秒）。O1 の2本目で測った拍
CUTS = [(2.2, 3.0, 1.6), (3.0, 4.5, 1.6), (5.35, 5.90, 1.0)]

INK = (0x3B, 0x24, 0x18)       # 明るさ約41。背景が変わっても明るさの差で読ませる
GOLD = (0xEE, 0xB0, 0x2E)      # 動画の金の円に合わせる
WHITE = (255, 255, 255)
LIGHT = (0xFF, 0xC8, 0x3C)     # 字が灯ったときの色（金の円と同じ光）

# 時刻（仕上がりの秒）
WORD_AT, STAGGER, LETTER = 0.55, 0.03, 0.36
RULE_AT, RULE_DUR = 0.92, 0.23
CAFE_AT, CAFE_DUR = 1.00, 0.36
GLINT_AT = 1.32                # 「Reptiles」が止まって 0.2 秒
EXIT_AT = 1.60                 # 跳んで来たら1コマの筋で退場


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

reveal = bezier(0.63, 0.37, 0.30, 0.94)      # 白い重ねが引く
silhouette = bezier(0.16, 1, 0.3, 1)        # 罫が伸びる
glint = bezier(0.52, 0.28, 0.17, 0.48)      # 閃きの減衰


def glyph(text, font, edge, line):
    """白い縁＋外の暗い細線つきの字（濃い塗り）と、同じ形の白（光の重ね）を返す"""
    w = int(font.getlength(text)) + 4 * edge
    asc, desc = font.getmetrics()
    h = asc + desc + 4 * edge
    o = (2 * edge, 2 * edge)
    base = Image.new("RGBA", (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(base)
    d.text(o, text, font=font, fill=INK + (255,), stroke_width=edge + line, stroke_fill=INK + (255,))
    d.text(o, text, font=font, fill=WHITE + (255,), stroke_width=edge, stroke_fill=WHITE + (255,))
    d.text(o, text, font=font, fill=INK + (255,))
    veil = Image.new("RGBA", (w, h), (0, 0, 0, 0)); v = ImageDraw.Draw(veil)
    v.text(o, text, font=font, fill=LIGHT + (255,))   # 灯の色。淡い地でも見えるよう、白ではなく金の光
    return base, veil, o


def with_alpha(im, a):
    if a >= 1: return im
    r, g, b, al = im.split()
    return Image.merge("RGBA", (r, g, b, al.point(lambda p: int(p * max(0, a)))))


def main():
    args = sys.argv[1:]
    src, out = args[0], args[1]
    W = int(args[args.index("--width") + 1]) if "--width" in args else 720
    tmp = pathlib.Path(tempfile.mkdtemp())

    # 1) 切って速さを変え、つなぐ
    parts = ";".join(f"[0:v]trim={a}:{b},setpts=(PTS-STARTPTS)/{s}[p{i}]" for i, (a, b, s) in enumerate(CUTS))
    cat = "".join(f"[p{i}]" for i in range(len(CUTS)))
    base = tmp / "base.mp4"
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", src, "-filter_complex",
                    f"{parts};{cat}concat=n={len(CUTS)}:v=1,fps={FPS},scale={W}:-2:flags=lanczos[v]",
                    "-map", "[v]", "-an", "-c:v", "libx264", "-crf", "12", str(base)], check=True)
    H = int(subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v", "-show_entries", "stream=height",
                            "-of", "csv=p=0", str(base)], capture_output=True, text=True).stdout.strip())
    dur = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0",
                                str(base)], capture_output=True, text=True).stdout.strip())

    # 2) 字を用意する（大きさは画面幅から）
    k = W / 720
    big = ImageFont.truetype(str(FONT_BLACK), int(112 * k))
    small = ImageFont.truetype(str(FONT_BLACK), int(36 * k))
    edge, line = max(2, int(W * 0.009)), max(1, int(1.5 * k))
    word = "Reptiles"
    letters = []
    x = 0.0
    for i, ch in enumerate(word):
        b, v, o = glyph(ch, big, edge, line)
        # 字の送りは、前までの綴りの長さで取る（字詰めを生かす）
        letters.append((ch, b, v, o, x))
        x = big.getlength(word[: i + 1]) + 2 * k * (i + 1)   # 字間を少し開ける
    word_w = x
    y_word = int(H * 0.812)   # 金の円の下端（約 0.808）より下
    x0 = (W - word_w) / 2

    cafe = "C A F E"
    cb, cv, co = glyph(cafe, small, max(2, edge - 2), line)
    y_cafe = y_word + 2 * edge + big.getmetrics()[0] + int(big.getmetrics()[1] * 0.55)   # p の下がりを避ける
    cx = (W - cb.width) / 2
    rule_len, rule_gap, rule_h = int(84 * k), int(18 * k), max(4, int(6 * k))

    asc = big.getmetrics()[0]
    # 閃きは R の縦棒の肩（濃い塗りの上なら白が立つ）
    glint_at = (x0 + big.getlength('R') * 0.30, y_word + 2 * edge + asc * 0.36)

    frames = tmp / "f"; frames.mkdir()
    n = int(round(dur * FPS))
    for fi in range(n):
        t = fi / FPS
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        spark = None   # 閃きは影を落とさないので、影のあとに重ねる
        if t < EXIT_AT + 1.0 / FPS:
            # Reptiles：1字ずつ、白く灯ってから色になる
            for i, (ch, b, v, o, lx) in enumerate(letters):
                u = (t - (WORD_AT + i * STAGGER)) / LETTER
                if u < 0: continue
                pos = (int(x0 + lx - o[0]), y_word)
                layer.alpha_composite(b, pos)
                layer.alpha_composite(with_alpha(v, 1 - reveal(u)), pos)
            # 金の罫：中央から左右へ
            r = silhouette((t - RULE_AT) / RULE_DUR)
            if r > 0:
                d = ImageDraw.Draw(layer)
                ymid = y_cafe + cb.height // 2
                L = int(rule_len * r)
                for sgn in (-1, 1):
                    inner = W / 2 + sgn * (cb.width / 2 + rule_gap)
                    xa, xb = sorted((inner, inner + sgn * L))
                    d.rounded_rectangle((xa - line, ymid - rule_h / 2 - line, xb + line, ymid + rule_h / 2 + line),
                                        radius=rule_h, fill=WHITE + (255,))
                    d.rounded_rectangle((xa, ymid - rule_h / 2, xb, ymid + rule_h / 2), radius=rule_h, fill=GOLD + (255,))
            # CAFE
            u = (t - CAFE_AT) / CAFE_DUR
            if u >= 0:
                layer.alpha_composite(cb, (int(cx), y_cafe))
                layer.alpha_composite(with_alpha(cv, 1 - reveal(u)), (int(cx), y_cafe))
            # 閃き：一瞬で最大、0.05 秒保って 0.27 秒で消える
            g = t - GLINT_AT
            if 0 <= g < 0.32:
                a = 1.0 if g < 0.05 else 1 - glint((g - 0.05) / 0.27)
                R = int(26 * k)
                # 透明の地も同じ色にしておく（黒い透明でぼかすと、縁が灰色に濁る）
                dot = Image.new("RGBA", (R * 4, R * 4), (255, 240, 200, 0)); dd = ImageDraw.Draw(dot)
                dd.ellipse((R, R, 3 * R, 3 * R), fill=(255, 240, 200, 200))
                dot = dot.filter(ImageFilter.GaussianBlur(R * 0.45))
                core = Image.new("RGBA", dot.size, (255, 255, 255, 0))
                ImageDraw.Draw(core).ellipse((2 * R - R // 4, 2 * R - R // 4, 2 * R + R // 4, 2 * R + R // 4), fill=(255, 255, 255, 255))
                dot.alpha_composite(core.filter(ImageFilter.GaussianBlur(R * 0.08)))
                spark = (with_alpha(dot, a), (int(glint_at[0] - 2 * R), int(glint_at[1] - 2 * R)))
            # 退場：1コマだけ横に伸びて薄くなり、次のコマで消える
            if EXIT_AT <= t < EXIT_AT + 1.0 / FPS:
                bb = layer.getbbox()
                if bb:
                    part = layer.crop(bb)
                    part = part.resize((int(part.width * 1.18), max(1, int(part.height * 0.92))))
                    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                    layer.alpha_composite(with_alpha(part, 0.45),
                                          (int((bb[0] + bb[2]) / 2 - part.width / 2), int((bb[1] + bb[3]) / 2 - part.height / 2)))
            elif t >= EXIT_AT + 1.0 / FPS:
                layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        bb = layer.getbbox()
        if bb and t < EXIT_AT:
            a = layer.split()[3].point(lambda p: int(p * 0.28))
            sh = Image.merge("RGBA", (*Image.new("RGB", (W, H), INK).split(), a)).filter(ImageFilter.GaussianBlur(6 * k))
            out_l = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            out_l.alpha_composite(sh, (0, int(5 * k)))
            out_l.alpha_composite(layer)
            layer = out_l
        if spark and t < EXIT_AT:
            layer.alpha_composite(*spark)
        layer.save(frames / f"{fi:04d}.png")

    # 3) 重ねて書き出す（縦長・H.264・音なし）
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(base), "-framerate", str(FPS), "-i",
                    str(frames / "%04d.png"), "-filter_complex", "[0:v][1:v]overlay=0:0:shortest=1[v]",
                    "-map", "[v]", "-an", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18",
                    "-movflags", "+faststart", out], check=True)
    print("書いた", out, f"{W}x{H}", f"{dur:.2f}秒")


if __name__ == "__main__":
    main()
