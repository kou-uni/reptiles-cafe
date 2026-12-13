"""動画の一部を 30コマ/秒で読み、光り方・広がりをコマごとの数で出す。
参考動画の「光の立ち上がりと引き」「札の入れ替え」を数えるのに使った（docs/design/staging-reference.md）。
うちの画面の録画にも、同じ物差しで当てられる。

  uv run -q --with numpy python -I tools/motion-curves.py <動画> <開始秒> <長さ秒> <mode> <x> <y> <w> <h>

mode:
  lum   = 枠内の平均輝度と、白（>235）の画素の割合
  span  = 枠内で「青い背景でない」列の左右端（札の幅）
  front = 枠内の各列の最大輝度から、白い光（>245）の左右端
"""
import sys, subprocess, numpy as np
v, t0, dur, mode = sys.argv[1], float(sys.argv[2]), float(sys.argv[3]), sys.argv[4]
x, y, w, h = map(int, sys.argv[5:9])
cmd = ["ffmpeg", "-v", "error", "-ss", str(t0), "-t", str(dur), "-i", v,
       "-vf", f"fps=30,crop={w}:{h}:{x}:{y}", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"]
raw = subprocess.run(cmd, capture_output=True, check=True).stdout
fr = np.frombuffer(raw, np.uint8).reshape(-1, h, w, 3).astype(np.float32)
for i, f in enumerate(fr):
    t = t0 + i / 30
    Y = 0.299 * f[..., 0] + 0.587 * f[..., 1] + 0.114 * f[..., 2]
    if mode == "lum":
        print(f"{t:6.3f} {i:3d} mean {Y.mean():6.1f} white {100*(Y>235).mean():5.1f}%")
    elif mode == "span":
        nb = (f[..., 2] - f[..., 0]) < 25          # 青背景は B-R が大きい
        col = nb.mean(axis=0) > 0.5
        idx = np.where(col)[0]
        print(f"{t:6.3f} {i:3d} " + (f"L {idx[0]:4d} R {idx[-1]:4d} W {idx[-1]-idx[0]:4d}" if len(idx) else "-"))
    elif mode == "front":
        c = Y.max(axis=0)
        idx = np.where(c > 245)[0]
        print(f"{t:6.3f} {i:3d} " + (f"white x {idx[0]:4d}..{idx[-1]:4d} n {len(idx):4d}" if len(idx) else "-"))
