"""フレームの窓の真ん中の桟（サッシ）を、窓ガラスのマゼンタに塗る（12/13 本人「窓の間のサッシも要らない」）。

桟は x≈282〜304 の縦の棒。その左右（LO・HI）が両方マゼンタの行＝窓ガラスの中だけ、LO〜HI をマゼンタにする。
窓の上の枠と下の窓台は、左右がマゼンタでない行なので残る。

  uv run -q --with numpy --with pillow python -I app/tools/open-sash.py \
      art/grok/pack9/frame-2.jpg art/grok/pack9/frame-3.jpg
"""
import sys
import numpy as np
from PIL import Image

src, dst = sys.argv[1], sys.argv[2]
LO, HI = 262, 324   # 桟の左右の、窓ガラスの列
fr = np.asarray(Image.open(src).convert('RGB')).copy()
f = fr.astype(float); r, g, b = f[..., 0], f[..., 1], f[..., 2]
mag = (np.minimum(r, b) - g) / (f.max(-1) + 1) > 0.25   # fill-frame.py と同じ見分け方
inside = mag[:, LO] & mag[:, HI]
fr[inside, LO:HI + 1] = (255, 0, 255)
Image.fromarray(fr).save(dst, quality=95)
ys = np.where(inside)[0]
print(dst, f'塗った行 {ys.size}（y {ys.min()}〜{ys.max()}）')
