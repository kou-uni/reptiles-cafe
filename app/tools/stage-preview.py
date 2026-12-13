"""板に3匹を置き、アプリの切り取り（Stage.plate と同じ式）を複数の寄りで並べる。
uv run -q --with pillow python -I app/tools/stage-preview.py <板> app/Resources/Video <出力> <z:ax:ay,z:ax:ay> sp:x:foot:h ..."""
import sys
from PIL import Image, ImageDraw
plate_p, pdir, out, cfgs = sys.argv[1:5]
spots = [s.split(":") for s in sys.argv[5:]]
P = Image.open(plate_p).convert("RGBA"); PW, PH = P.size
for sp, x, foot, h in spots:
    a = Image.open(f"{pdir}/actor-{sp}-idle.png").convert("RGBA"); a = a.crop(a.getchannel("A").getbbox())
    th = float(h) * PH; s = th / a.height; a = a.resize((round(a.width * s), round(th)), Image.LANCZOS)
    P.alpha_composite(a, (round(float(x) * PW - a.width / 2), round(float(foot) * PH - a.height)))
W, H = 402, 874; asp = 9 / 16
cols = [(255, 40, 40, 255), (40, 120, 255, 255), (20, 170, 60, 255)]
phones, rects = [], []
for i, c in enumerate(cfgs.split(",")):
    z, ax, ay = map(float, c.split(":"))
    h = max(H, W / asp) * 1.03; w = h * asp; axp, ayp = W * ax, H * ay
    x0 = axp + ((W - w) / 2 - axp) * z; y0 = ayp + ((H - h) / 2 - ayp) * z; w *= z; h *= z
    k = PW / w; vis = (-x0 * k, -y0 * k, (W - x0) * k, (H - y0) * k)
    print("z %.2f a(%.2f,%.2f): x %.3f-%.3f y %.3f-%.3f header %.3f card %.3f stretch %.2fx" % (
        z, ax, ay, vis[0] / PW, vis[2] / PW, vis[1] / PH, vis[3] / PH, (90 - y0) / h, (631 - y0) / h, 3 * w / PW))
    ph = P.crop(tuple(round(v) for v in vis)).resize((W, H), Image.LANCZOS)
    d = ImageDraw.Draw(ph, "RGBA"); d.rectangle((0, 0, W, 90), fill=(20, 20, 30, 140)); d.rectangle((0, 631, W, H), fill=(20, 20, 30, 140))
    d.rectangle((0, 0, W - 1, H - 1), outline=cols[i], width=4)
    phones.append(ph); rects.append((vis, cols[i]))
full = P.resize((round(PW * H / PH), H), Image.LANCZOS); f = H / PH
dd = ImageDraw.Draw(full)
for vis, col in rects: dd.rectangle(tuple(round(v * f) for v in vis), outline=col, width=3)
o = Image.new("RGBA", (len(phones) * (W + 12) + full.width, H), (255, 255, 255, 255))
for i, ph in enumerate(phones): o.paste(ph, (i * (W + 12), 0))
o.paste(full, (len(phones) * (W + 12), 0))
o.convert("RGB").save(out)
