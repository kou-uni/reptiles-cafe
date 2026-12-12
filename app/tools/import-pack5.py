#!/usr/bin/env python3
"""パック5の採用表（art/grok/pack5/selection.json）を読み、アプリへ入れる。

    cd app && uv run --with pillow --with numpy python -I tools/import-pack5.py

- 背景の板 → Assets の stage-day / stage-night。mp4 なら動く板 Resources/Video/stage-<時>.mp4 も（止め絵はその最初のコマ）
- 決めポーズ → hero-<種>（tools/cut-hero.py で切り抜く）
- 役者 → Resources/Video/actor-<種>-<動き>.mov（緑を抜いた透明つき HEVC）
    idle            そのまま前へループ（ホームポーズで始まりホームポーズで終わる）
    tap feed relief cheer   1回だけ。動きが収まったところで切る（長い余韻で待たせない）
    cold hot        ホームポーズ→その様子→ホームポーズ、の真ん中だけを往復させる
    sleep           横になった止め絵に、呼吸だけを付けた4秒のループ
                    （Grok の寝る動画は、立ったまま目を閉じるだけで寝て見えなかった）
- 動画の中でホームポーズの体が占める枠 → Sources/Design/ActorBoxes.swift（舞台で居場所に合わせる）
生の素材（raw/）の動画は大きいので git に入れない。採用表と、できたものだけを入れる
"""
import json, math, pathlib, subprocess, sys, tempfile

import numpy as np
from PIL import Image

APP = pathlib.Path(__file__).resolve().parent.parent
PACK = APP.parent / 'art/grok/pack5'
RAW = PACK / 'raw'
VID = APP / 'Resources/Video'
ASSETS = APP / 'Resources/Assets.xcassets'
S = 560            # 役者の動画の一辺
FPS = 24
MIDDLE = (1.25, 6.25)  # 寒い・暑い：往復させる真ん中


def key_color(rgb: np.ndarray) -> str:
    """縁の色の中央値を、抜く緑にする（静止画と動画で緑の濃さが違う）"""
    b = np.concatenate([rgb[:6].reshape(-1, 3), rgb[-6:].reshape(-1, 3), rgb[:, :6].reshape(-1, 3), rgb[:, -6:].reshape(-1, 3)])
    r, g, bl = np.median(b, axis=0).astype(int)
    return f'0x{r:02X}{g:02X}{bl:02X}'


def first_rgb(src: pathlib.Path) -> np.ndarray:
    out = subprocess.run(['ffmpeg', '-v', 'error', '-i', str(src), '-frames:v', '1', '-vf', f'scale={S}:{S},format=rgb24',
                          '-f', 'rawvideo', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(out, np.uint8).reshape(S, S, 3)


def keyf(src: pathlib.Path) -> str:
    c = key_color(first_rgb(src))
    return (f'scale={S}:{S},crop=iw:ih-4:0:2,chromakey={c}:0.20:0.08,despill=type=green:mix=0.6:expand=0.1,'
            f'format=rgba,pad={S}:{S}:0:2:color=black@0')


def alpha_frames(src: pathlib.Path, fps=12, size=140, trim=None) -> np.ndarray:
    pre = ['-ss', str(trim[0]), '-to', str(trim[1])] if trim else []
    out = subprocess.run(['ffmpeg', '-v', 'error', '-i', str(src), *pre, '-vf', f'{keyf(src)},fps={fps},scale={size}:{size}',
                          '-f', 'rawvideo', '-pix_fmt', 'rgba', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(out, np.uint8).reshape(-1, size, size, 4)[..., 3]


def bbox(a: np.ndarray):
    ys, xs = np.where(a > 128)
    h, w = a.shape
    return (xs.min() / w, ys.min() / h, (xs.max() + 1) / w, (ys.max() + 1) / h)


def duration(src: pathlib.Path) -> float:
    return float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', str(src)],
                                capture_output=True, text=True, check=True).stdout)


def onset(src: pathlib.Path) -> float:
    """1回だけの動き：最初のコマ（ホームポーズ）から離れ始める時刻の少し前"""
    a = alpha_frames(src) > 128
    diff = np.array([(f ^ a[0]).mean() for f in a])
    moving = np.where(diff > 0.006)[0]
    return round(max((moving[0] - 1) / 12, 0), 2) if len(moving) else 0.0


def settle(src: pathlib.Path) -> float:
    """1回だけの動き：最初のコマ（ホームポーズ）から離れていた最後の時刻＋少し"""
    a = alpha_frames(src) > 128
    diff = np.array([(f ^ a[0]).mean() for f in a])
    moving = np.where(diff > 0.006)[0]
    end = (moving[-1] + 5) / 12 if len(moving) else 2.0
    return round(min(max(end, 1.5), duration(src)), 2)


ENC = ['-an', '-c:v', 'hevc_videotoolbox', '-alpha_quality', '0.85', '-q:v', '62', '-tag:v', 'hvc1', '-pix_fmt', 'bgra']


def encode(src: pathlib.Path, out: pathlib.Path, mode: str, trim=None):
    pre = ['-ss', str(trim[0]), '-to', str(trim[1])] if trim else []
    # 再生側（AVPlayerLayer）は色を「透明度を掛けた後」として足すので、ここで掛けておく。
    # 掛けないと、抜いた所に残った色が薄い四角になって見える
    k = keyf(src) + ',format=gbrap,premultiply=inplace=1'
    if mode == 'pingpong':
        fc = f'[0:v]{k},split[a][b];[b]reverse[r];[a][r]concat=n=2:v=1:a=0,format=bgra[v]'
    else:
        fc = f'[0:v]{k},format=bgra[v]'
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', str(src), *pre, '-filter_complex', fc, '-map', '[v]', *ENC, str(out)], check=True)


# 白い息のような、半分透けた白いものが出る動画。緑の量で色を分けて抜く（chromakey だと灰色の破片になって見えた）。
# 白い体の子は、この抜き方だと他の動画より白がクリームに寄って揃わないので使わない
UNMIX = {('bearded', 'cold')}


def unmix_frames(src: pathlib.Path, trim) -> tuple[np.ndarray, np.ndarray]:
    """元の色 = 透明度×前景 + (1−透明度)×緑 を解いて、前景の色と透明度を出す（緑の量＝緑が赤・青を超えた分で測る）"""
    out = subprocess.run(['ffmpeg', '-v', 'error', '-i', str(src), '-ss', str(trim[0]), '-to', str(trim[1]),
                          '-vf', f'scale={S}:{S},format=rgb24', '-f', 'rawvideo', '-'], capture_output=True, check=True).stdout
    c = np.frombuffer(out, np.uint8).reshape(-1, S, S, 3).astype(np.float32)
    kc = key_color(first_rgb(src))
    k = np.array([int(kc[i:i + 2], 16) for i in (2, 4, 6)], np.float32)
    a = 1 - (c[..., 1] - np.maximum(c[..., 0], c[..., 2])) / (k[1] - max(k[0], k[2]))
    a = np.clip((a - 0.10) / 0.80, 0, 1)
    a[:, :2], a[:, -2:] = 0, 0          # 縁の2画素は、他の動画と同じく捨てる
    # 息は動画の枠の外へ出ていく。枠で切れて直線の縁が見えないよう、枠に近いほど薄くする（体は枠から 70 画素以上内側）
    yy, xx = np.mgrid[0:S, 0:S]
    a *= np.clip(np.minimum(np.minimum(xx, S - 1 - xx), np.minimum(yy, S - 1 - yy)) / 56, 0, 1)
    f = np.clip((c - (1 - a[..., None]) * k) / np.maximum(a[..., None], 1e-3), 0, 255)
    f[..., 1] = np.minimum(f[..., 1], np.maximum(f[..., 0], f[..., 2]))   # 残った緑のにじみ
    return f, a


def encode_unmixed(src: pathlib.Path, out: pathlib.Path, trim) -> Image.Image:
    """寒い・暑いの往復を、緑の量で抜いて書く。返り値は止め絵（最初のコマ）"""
    f, a = unmix_frames(src, trim)
    pre = np.concatenate([f * a[..., None], (a * 255)[..., None]], axis=-1).round().astype(np.uint8)   # 透明度を掛けた色
    seq = np.concatenate([pre, pre[::-1]])
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', f'{S}x{S}', '-r', str(FPS), '-i', '-',
                    *ENC, str(out)], input=seq.tobytes(), check=True)
    return Image.fromarray(np.concatenate([f[0], (a[0] * 255)[..., None]], axis=-1).round().astype(np.uint8), 'RGBA')


def keyed_still(src: pathlib.Path) -> Image.Image:
    """静止画の緑を抜く（動画と同じ式で）。一辺 S に縮める"""
    with tempfile.TemporaryDirectory() as t:
        png = pathlib.Path(t) / 'k.png'
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', str(src), '-vf', keyf(src), str(png)], check=True)
        im = np.array(Image.open(png).convert('RGBA'))
    # 寝た止め絵は、全体に緑がかかっていて体まで半分抜ける（かすれ 0.77・おぼろ 0.68 の透け）。
    # 体の中は不透明に戻し、縁のなだらかさだけ残す
    a = im[..., 3].astype(np.float32)
    im[..., 3] = np.clip((a - 24) * 255 / (150 - 24), 0, 255).astype(np.uint8)
    return Image.fromarray(im, 'RGBA')


def keyed_frame(src: pathlib.Path, at: float = 0) -> Image.Image:
    """動画のコマ（既定は最初）の緑を抜く（動画と同じ式で）"""
    with tempfile.TemporaryDirectory() as t:
        png = pathlib.Path(t) / 'f.png'
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-ss', str(at), '-i', str(src), '-frames:v', '1', '-vf', keyf(src), str(png)],
                       check=True)
        return Image.open(png).convert('RGBA').copy()


def breathe(sleep_src: pathlib.Path, home_src: pathlib.Path, idle_box, out: pathlib.Path):
    """止め絵を、動画のホームポーズと同じ位置・大きさに合わせ、呼吸だけを付ける"""
    home, sleep = keyed_still(home_src), keyed_still(sleep_src)
    hb = bbox(np.array(home)[..., 3])
    # 止め絵のホームポーズ → 動画のホームポーズ へ写す（足もとの中心をそろえ、体の高さを合わせる）
    s = (idle_box[3] - idle_box[1]) / (hb[3] - hb[1])
    dx = (idle_box[0] + idle_box[2]) / 2 - s * (hb[0] + hb[2]) / 2
    dy = idle_box[3] - s * hb[3]
    big = sleep.resize((round(S * s), round(S * s)), Image.LANCZOS)
    base = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    base.paste(big, (round(dx * S), round(dy * S)))
    sb = bbox(np.array(base)[..., 3])
    # 寝た姿は止め絵の中で高い所に描かれていることがある。体の下端を、起きている時の足もとへ下ろす
    lift = round((idle_box[3] - sb[3]) * S)
    if lift:
        moved = Image.new('RGBA', (S, S), (0, 0, 0, 0))
        moved.paste(base, (0, lift))
        base = moved
        sb = bbox(np.array(base)[..., 3])
    foot, cx = sb[3] * S, (sb[0] + sb[2]) / 2 * S   # 足もとと体の中心は動かさない
    n = FPS * 4
    with tempfile.TemporaryDirectory() as t:
        for i in range(n):
            k = math.sin(2 * math.pi * i / n)
            sy, sx = 1 + 0.022 * k, 1 - 0.006 * k
            w, h = round(S * sx), round(S * sy)
            c = Image.new('RGBA', (S, S), (0, 0, 0, 0))
            c.paste(base.resize((w, h), Image.LANCZOS), (round(cx - cx * sx), round(foot - foot * sy)))
            c.save(f'{t}/f{i:03d}.png')
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-framerate', str(FPS), '-i', f'{t}/f%03d.png',
                        '-vf', 'format=gbrap,premultiply=inplace=1', *ENC, str(out)], check=True)
    return base


def plate_video(part: str, src: pathlib.Path):
    """動く背景の板（Grok の動画）。板と同じ 1008×1792 に幅で合わせ（上下を少し切る）、
    終わりの1秒を始まりへ溶かして継ぎ目のないループにする。止め絵は、その最初のコマ（ぼかした背景・遅い端末用）"""
    W, H, x = 1008, 1792, 1.0
    d = duration(src)
    fit = f'scale={W}:-2:flags=lanczos,crop={W}:{H},unsharp=5:5:0.5,setsar=1,fps=24'
    fc = (f'[0:v]{fit},split[a][b];[a]trim={x}:{d:.3f},setpts=PTS-STARTPTS[a2];[b]trim=0:{x},setpts=PTS-STARTPTS[b2];'
          f'[a2][b2]xfade=transition=fade:duration={x}:offset={d - 2 * x:.3f},format=yuv420p[v]')
    out = VID / f'stage-{part}.mp4'
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', str(src), '-filter_complex', fc, '-map', '[v]', '-an',
                    '-c:v', 'hevc_videotoolbox', '-q:v', '65', '-tag:v', 'hvc1', '-movflags', '+faststart', str(out)], check=True)
    with tempfile.TemporaryDirectory() as t:
        jpg = pathlib.Path(t) / 'p.jpg'
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', str(out), '-frames:v', '1', '-q:v', '2', str(jpg)], check=True)
        imageset(f'stage-{part}', jpg)
    return out


def imageset(name: str, src: pathlib.Path):
    d = ASSETS / f'{name}.imageset'
    d.mkdir(exist_ok=True)
    for old in d.glob('*.jpg'):
        old.unlink()
    (d / f'{name}.jpg').write_bytes(src.read_bytes())
    (d / 'Contents.json').write_text(json.dumps({'images': [{'filename': f'{name}.jpg', 'idiom': 'universal'}],
                                                 'info': {'author': 'xcode', 'version': 1}}, indent=2) + '\n')


def main():
    sel = json.loads((PACK / 'selection.json').read_text())
    only = sys.argv[sys.argv.index('--only') + 1] if '--only' in sys.argv else None
    VID.mkdir(parents=True, exist_ok=True)
    if not only:
        for part, f in sel['plates'].items():
            if f.endswith('.mp4'):
                out = plate_video(part, RAW / f)
                print('板', part, f, f'動く板 {out.stat().st_size // 1024}KB')
            else:
                imageset(f'stage-{part}', RAW / f)
                (VID / f'stage-{part}.mp4').unlink(missing_ok=True)
                print('板', part, f)
        for sp, f in sel['heroes'].items():
            subprocess.run([sys.executable, '-I', str(APP / 'tools/cut-hero.py'), str(RAW / f), f'hero-{sp}'], check=True,
                           capture_output=True)
            print('決めポーズ', sp, f)
    boxes = {}
    for sp, acts in sel['actors'].items():
        if only and sp != only:
            continue
        idle = RAW / acts['idle']
        box = bbox(alpha_frames(idle, size=S)[0])
        boxes[sp] = box
        for act, f in acts.items():
            if act == 'home':
                continue
            src, out = RAW / f, VID / f'actor-{sp}-{act}.mov'
            if act == 'idle':
                encode(src, out, 'loop'); note = '前へループ'
                keyed_frame(src).save(VID / f'actor-{sp}-idle.png', optimize=True)
            elif act == 'sleep':
                breathe(src, RAW / acts['home'], box, out).save(VID / f'actor-{sp}-sleep.png', optimize=True); note = '止め絵＋呼吸'
            elif act in ('cold', 'hot') and (sp, act) in UNMIX:
                encode_unmixed(src, out, MIDDLE).save(VID / f'actor-{sp}-{act}.png', optimize=True)
                note = f'真ん中 {MIDDLE} を往復・緑の量で抜く'
            elif act in ('cold', 'hot'):
                encode(src, out, 'pingpong', MIDDLE); note = f'真ん中 {MIDDLE} を往復'
                keyed_frame(src, MIDDLE[0]).save(VID / f'actor-{sp}-{act}.png', optimize=True)
            else:
                start, end = onset(src), settle(src)
                encode(src, out, 'once', (start, end)); note = f'{start}〜{end}秒'
            # 最初のコマの体の枠が、ホームポーズからずれていないか
            fb = bbox(alpha_frames(src, size=S, trim=MIDDLE if act in ('cold', 'hot') else None)[0]) if act != 'sleep' else None
            drift = max(abs(a - b) for a, b in zip(fb, box)) if fb else 0
            print(f'{sp:8s} {act:6s} {f:28s} {note:18s} {out.stat().st_size // 1024:5d}KB' + (f'  ずれ {drift:.3f}' if drift > 0.02 else ''))
    if boxes and not only:
        lines = ['// 生成物：tools/import-pack5.py が書く。手で直さない', 'import CoreGraphics', '', 'extension Act {',
                 '    /// 動画（正方形）の中で、ホームポーズの体が占める枠（0〜1）。舞台ではこの枠を居場所に合わせる',
                 '    static func box(_ sp: Species) -> CGRect {', '        switch sp {']
        for sp, (x0, y0, x1, y1) in boxes.items():
            lines.append(f'        case .{sp}: CGRect(x: {x0:.4f}, y: {y0:.4f}, width: {x1 - x0:.4f}, height: {y1 - y0:.4f})')
        lines += ['        }', '    }', '}', '']
        (APP / 'Sources/Design/ActorBoxes.swift').write_text('\n'.join(lines))
        print('枠', {k: [round(v, 3) for v in b] for k, b in boxes.items()})


if __name__ == '__main__':
    main()
