#!/usr/bin/env python3
"""みまもりの観察動画（Grok の動画）を取り込む。頼み方は docs/design/grok-pack-6.md

  uv run python -I tools/import-watch.py crested awake base.mp4                      # 1本だけ
  uv run python -I tools/import-watch.py crested awake base.mp4 lick.mp4 base.mp4 tongue.mp4   # 並べた順につなぐ
  uv run python -I tools/import-watch.py leopard sleep base.mp4 --out /tmp/try.mp4   # 試すだけ

舞台の板と同じ 1008×1792（9:16）に合わせ（はみ出しは切る）、並べた動画を1秒ずつ溶かしてつなぎ、
最後を最初へ溶かして継ぎ目のないループにする。どの動画も同じ姿勢で始まり終わる約束なので、溶かせば渡る。
呼吸だけの動画の間に、仕草の動画を挟むと、同じ仕草が数秒おきに繰り返されない（寄っている40秒のあいだ）。
音は入れない（Grok の動画には音が付くことがある。アプリは音を出さない）。
置き場は Resources/Video/watch-<種>-<awake|sleep>.mp4。入れたら Xcode の入れ物を作り直す（xcodegen）。
"""
import pathlib
import shutil
import subprocess
import sys

APP = pathlib.Path(__file__).resolve().parent.parent
VID = APP / 'Resources' / 'Video'
SPECIES = ('bearded', 'leopard', 'crested')
STATES = ('awake', 'sleep')
W, H, FADE = 1008, 1792, 1.0


def duration(src: pathlib.Path) -> float:
    return float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', str(src)],
                                capture_output=True, text=True, check=True).stdout)


def main():
    args = sys.argv[1:]
    out = None
    if '--out' in args:
        i = args.index('--out')
        out = pathlib.Path(args[i + 1]).expanduser()
        del args[i:i + 2]
    if len(args) < 3 or args[0] not in SPECIES or args[1] not in STATES:
        sys.exit(__doc__)
    sp, st, srcs = args[0], args[1], [pathlib.Path(a).expanduser() for a in args[2:]]
    ds = [duration(s) - 0.05 for s in srcs]   # 端のコマの揺れぶん、少し内側で切る
    for s, d in zip(srcs, ds):
        if d < 3 * FADE:
            sys.exit(f'{s.name} は {d:.1f} 秒。つなぐには {3 * FADE:.0f} 秒以上いる')
    fit = (f'scale={W}:{H}:force_original_aspect_ratio=increase:flags=lanczos,crop={W}:{H},setsar=1,fps=24,'
           f'format=yuv420p,settb=AVTB')
    parts = [f'[{i}:v]trim=0:{d:.3f},setpts=PTS-STARTPTS,{fit}[v{i}]' for i, d in enumerate(ds)]
    cur, length = '[v0]', ds[0]
    for i in range(1, len(ds)):   # 並べた順に、1秒ずつ溶かしてつなぐ
        parts.append(f'{cur}[v{i}]xfade=transition=fade:duration={FADE}:offset={length - FADE:.3f}[c{i}]')
        cur, length = f'[c{i}]', length + ds[i] - FADE
    parts.append(f'{cur}split[a][b];[a]trim={FADE}:{length:.3f},setpts=PTS-STARTPTS[a2];'   # 最後を最初へ溶かす
                 f'[b]trim=0:{FADE},setpts=PTS-STARTPTS[b2];'
                 f'[a2][b2]xfade=transition=fade:duration={FADE}:offset={length - 2 * FADE:.3f},format=yuv420p[v]')
    out = out or VID / f'watch-{sp}-{st}.mp4'
    ins = [x for s in srcs for x in ('-i', str(s))]
    subprocess.run(['ffmpeg', '-v', 'error', '-y', *ins, '-filter_complex', ';'.join(parts), '-map', '[v]', '-an',
                    '-c:v', 'hevc_videotoolbox', '-q:v', '65', '-tag:v', 'hvc1', '-movflags', '+faststart', str(out)],
                   check=True)
    print(f'{out}  {duration(out):.1f} 秒')
    if out.parent == VID and shutil.which('xcodegen'):
        subprocess.run(['xcodegen', 'generate', '--quiet'], cwd=APP, check=True)   # 新しい動画を入れ物に載せる


if __name__ == '__main__':
    main()
