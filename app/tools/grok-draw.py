"""Grok の画像 API（xAI）で、パック9の「写真から」4本を描く。

鍵は環境変数 XAI_API_KEY から読むだけ。ファイルにもログにも書かない。Mac のターミナルで：

  read -s "XAI_API_KEY?xAI のキー: " && echo && export XAI_API_KEY && python3 -I app/tools/grok-draw.py; unset XAI_API_KEY

プロンプトは docs/design/grok-pack-9.md の「#### O-n 写真から」の直後のコードブロックを、そのまま使う
（API 用に、添えた絵の呼び名 <IMAGE_0>・<IMAGE_1> の1行だけを先頭に足す）。
添える写真は ~/Library/Caches/reptiles-cafe/view-refs/ に置く（リポジトリには入れない）。
ニューヨークの今の絵だけは、リポジトリの art/grok/pack9/view-1-ny-b.jpg を使う。
描いた絵は art/grok/pack9/api/ に、送ったプロンプト・費用・かかった秒数の記録（.json）と並べて置く。
費用は grok-imagine-image-2.0 で 1枚 $0.04（2026-12-13 に docs.grok.com の料金表で確認）。

  --dry      送らずに、プロンプトと添える絵だけ確かめる
  O-2 など   その番号だけ描く
"""
import base64
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
DOC = REPO / 'docs/design/grok-pack-9.md'
REFS = Path.home() / 'Library/Caches/reptiles-cafe/view-refs'
OUT = REPO / 'art/grok/pack9/api'
LAST = Path.home() / 'Library/Caches/reptiles-cafe/grok-draw-last.json'  # 走り終わった印（鍵は書かない）
CANVAS = REPO / 'art/grok/pack9/canvas-9x16.png'  # 白い縦長の紙（手で描くとき、仕上がりを縦長にするため。プロンプトが1枚目に数える）
MODEL, ASPECT, RES = 'grok-imagine-image-2.0', '9:16', '1k'
JOBS = [
    ('O-1', 'view-1-ny-api', [REPO / 'art/grok/pack9/view-1-ny-b.jpg', REFS / 'N2.jpg']),
    ('O-2', 'view-2-arab-api', [CANVAS, REFS / 'A3.jpg']),
    ('O-3', 'view-3-hawaii-api', [CANVAS, REFS / 'H2.jpg', REFS / 'H1.jpg']),
    ('O-4', 'view-4-greece-api', [CANVAS, REFS / 'G1.jpg', REFS / 'G3.jpg']),
]
ORD = ['first', 'second', 'third', 'fourth', 'fifth']


def prompt_for(code):
    doc = DOC.read_text(encoding='utf-8')
    m = re.search(rf'^#### {code} 写真から.*?^```\n(.*?)^```', doc, re.S | re.M)
    if not m:
        sys.exit(f'{code} のプロンプトが {DOC.name} に見つかりません')
    return m.group(1).strip()


def data_url(p):
    mime = 'image/png' if p.suffix == '.png' else 'image/jpeg'
    return f'data:{mime};base64,' + base64.b64encode(p.read_bytes()).decode()


def draw(code, name, refs, key, dry):
    """1本描く。結果を1行の文字列で返す（走り終わった印に書く）。"""
    missing = [str(p) for p in refs if not p.exists()]
    if missing:
        print(code, '添える絵がありません:', missing)
        return 'missing refs'
    names = ', '.join(f'<IMAGE_{i}> is the {ORD[i]} attached picture' for i in range(len(refs)))
    prompt = f'{names}.\n\n{prompt_for(code)}'
    body = {'model': MODEL, 'prompt': prompt, 'aspect_ratio': ASPECT, 'resolution': RES,
            'n': 1, 'response_format': 'b64_json'}
    if len(refs) == 1:
        body['image'] = {'url': data_url(refs[0])}
    else:
        body['images'] = [{'url': data_url(p)} for p in refs]
    if dry:
        print(code, name, [f'{p.name} {p.stat().st_size // 1024}KB' for p in refs],
              f'prompt {len(prompt)} chars:', prompt[:150].replace('\n', ' '), '…')
        return 'dry'
    req = urllib.request.Request('https://api.x.ai/v1/images/edits', data=json.dumps(body).encode(),
                                 headers={'Authorization': f'Bearer {key}', 'Content-Type': 'application/json'})
    t = time.time()
    try:
        r = json.load(urllib.request.urlopen(req, timeout=600))
    except urllib.error.HTTPError as e:
        msg = e.read().decode(errors='replace')[:600]
        print(code, 'HTTP', e.code, msg)
        return f'HTTP {e.code} {msg}'
    except (urllib.error.URLError, TimeoutError) as e:
        print(code, 'つながらない:', e)
        return f'network {e}'
    try:
        d = r['data'][0]
        img = base64.b64decode(d['b64_json'])
    except (KeyError, IndexError, TypeError, ValueError) as e:
        print(code, '絵が返ってこなかった:', repr(e), 'keys:', list(r) if isinstance(r, dict) else type(r))
        return f'no image {e!r}'
    ext = {'image/png': 'png', 'image/webp': 'webp'}.get(d.get('mime_type'), 'jpg')
    out = OUT / f'{name}.{ext}'
    out.write_bytes(img)
    cost = ((r.get('usage') or {}).get('cost_in_usd_ticks') or 0) / 1e10
    log = {'code': code, 'model': MODEL, 'aspect_ratio': ASPECT, 'resolution': RES,
           'refs': [str(p.relative_to(REPO)) if p.is_relative_to(REPO) else f'view-refs/{p.name}' for p in refs],
           'prompt': prompt, 'revised_prompt': d.get('revised_prompt'), 'cost_usd': cost,
           'seconds': round(time.time() - t, 1), 'at': time.strftime('%Y-%m-%d %H:%M:%S')}
    (OUT / f'{name}.json').write_text(json.dumps(log, ensure_ascii=False, indent=1), encoding='utf-8')
    print(code, '->', out, f'{time.time() - t:.0f}秒', f'${cost:.3f}')
    return f'ok {out.name}'


def main():
    dry = '--dry' in sys.argv
    only = [a for a in sys.argv[1:] if a.startswith('O-')]
    key = os.environ.get('XAI_API_KEY', '')
    if not dry and not key:
        sys.exit('XAI_API_KEY がありません。上の read -s の1行で入れてください')
    OUT.mkdir(parents=True, exist_ok=True)
    done = {}
    try:
        for code, name, refs in JOBS:
            if not only or code in only:
                done[code] = draw(code, name, refs, key, dry)
    finally:
        if not dry:
            LAST.parent.mkdir(parents=True, exist_ok=True)
            LAST.write_text(json.dumps({'at': time.strftime('%Y-%m-%d %H:%M:%S'), 'results': done},
                                       ensure_ascii=False, indent=1), encoding='utf-8')


main()
