"""パック5の確認ページ。そろっているかの表と、候補が複数あるものを並べて選ぶページを手元に立てる。

    python3 -I app/tools/judge-pack5.py          # http://127.0.0.1:8833
    python3 -I app/tools/judge-pack5.py --port 8834

選ぶと art/grok/pack5/selection.json を書き換える。アプリへの反映は tools/import-pack5.py を流し直してから、
ビルドして入れ直す。外には出さない（127.0.0.1 だけで待つ）
"""
import html
import json
import pathlib
import re
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

ROOT = pathlib.Path(__file__).resolve().parents[2]
PACK = ROOT / 'art/grok/pack5'
RAW = PACK / 'raw'
SEL = PACK / 'selection.json'

NAMES = {'bearded': 'とろび', 'leopard': 'かすれ', 'crested': 'おぼろ', 'day': '昼', 'night': '夜'}
ACTS = {'home': 'ホームポーズ', 'idle': 'いつも', 'tap': 'さわった', 'feed': 'ごはん', 'relief': 'うんち',
        'cheer': 'よろこぶ', 'sleep': 'ねる', 'cold': 'さむい', 'hot': 'あつい'}

# 期待するもの：(区分, 鍵, 説明)
EXPECT = (
    [('A', sp, f'{NAMES[sp]}の決めポーズ') for sp in ('bearded', 'leopard', 'crested')]
    + [('B', p, f'{NAMES[p]}の板（キャラなし）') for p in ('day', 'night')]
    + [('C', p, f'{NAMES[p]}の背景動画') for p in ('day', 'night')]
    + [('D', f'{sp}-{a}', f'{NAMES[sp]}・{ACTS[a]}の止め絵') for sp in ('bearded', 'leopard', 'crested')
       for a in ('home', 'sleep', 'cold', 'hot')]
    + [('E', f'{sp}-{a}', f'{NAMES[sp]}・{ACTS[a]}の動画') for sp in ('bearded', 'leopard', 'crested')
       for a in ('idle', 'tap', 'feed', 'relief', 'cheer', 'sleep', 'cold', 'hot')]
)

# 無くても困らない・使わない理由
NOTES = {
    ('C', 'day'): 'アプリでは使わない（416×752 で、画面に敷くには粗い）',
    ('C', 'night'): 'アプリでは使わない（416×752 で、画面に敷くには粗い）',
    ('B', 'night'): '居場所は昼の板（t038）で測っている。夜は、岩・丸太の棚・切り株が昼と同じ所にある案を選ぶ（ずれると夜だけ足が浮く）',
    ('D', 'bearded-hot'): '無くてよい（あつい の動画がある）',
    ('D', 'leopard-cold'): '無くてよい（さむい の動画がある）',
    ('D', 'bearded-cold'): '控え（さむい は動画を使う）',
    ('D', 'leopard-hot'): '控え（あつい は動画を使う）',
    ('D', 'crested-cold'): '控え（さむい は動画を使う）',
    ('D', 'crested-hot'): '控え（あつい は動画を使う）',
    ('E', 'bearded-sleep'): '控え（寝て見えないので、D の寝顔に呼吸を付けて使う）',
    ('E', 'leopard-sleep'): '控え（寝て見えないので、D の寝顔に呼吸を付けて使う）',
    ('E', 'crested-sleep'): '控え（寝て見えないので、D の寝顔に呼吸を付けて使う）',
}


def files():
    return sorted(p.name for p in RAW.iterdir() if p.is_file() and not p.name.startswith('.'))


def key_of(name: str):
    m = re.match(r'([A-E])-(.+)-t(\d+)\.(jpg|mp4)$', name)
    return (m.group(1), m.group(2)) if m else None


def target(group, key):
    """候補の組 → selection.json のどこを書き換えるか"""
    if group == 'A':
        return ['heroes', key]
    if group == 'B':
        return ['plates', key]
    if group == 'E':
        sp, act = key.split('-', 1)
        if act != 'sleep':
            return ['actors', sp, act]
    if group == 'D':
        sp, act = key.split('-', 1)
        if act in ('home', 'sleep'):
            return ['actors', sp, act]
    return None


def chosen(sel, path):
    v = sel
    for k in path or []:
        v = v.get(k, {}) if isinstance(v, dict) else {}
    return v if isinstance(v, str) else None


def media(name, big=False):
    src = f'/raw/{html.escape(name)}'
    w = 340 if big else 180
    if name.endswith('.mp4'):
        return (f'<video src="{src}" width="{w}" muted loop playsinline preload="{"auto" if big else "metadata"}"'
                f'{" autoplay" if big else " onmouseenter=this.play() onmouseleave=this.pause()"}></video>')
    return f'<img src="{src}" width="{w}" loading="lazy" alt="">'


def page():
    sel = json.loads(SEL.read_text())
    fs = files()
    by = {}
    for f in fs:
        k = key_of(f)
        if k:
            by.setdefault(k, []).append(f)

    # そろい表
    rows, have, need = [], 0, 0
    for g, k, label in EXPECT:
        got = by.get((g, k), [])
        note = NOTES.get((g, k), '')
        need += 1
        have += bool(got)
        use = chosen(sel, target(g, k))
        state = ('<span class="ok">あり</span>' if got else
                 '<span class="miss">なし</span>' if not note.startswith('無くてよい') else '<span class="soft">なし</span>')
        takes = ' '.join(f'<a href="#f-{html.escape(f)}">t{key_of(f) and f.rsplit("-t", 1)[1].split(".")[0]}</a>'
                         + (' <b>採用</b>' if f == use else '') for f in got)
        rows.append(f'<tr><td>{g}</td><td>{html.escape(label)}</td><td>{state}</td><td>{takes}</td>'
                    f'<td class="note">{html.escape(note)}</td></tr>')

    # 候補が複数ある組
    groups = []
    for (g, k), fl in by.items():
        if len(fl) < 2:
            continue
        path = target(g, k)
        use = chosen(sel, path)
        label = next((l for gg, kk, l in EXPECT if gg == g and kk == k), k)
        cards = []
        for f in fl:
            on = f == use
            btn = (f'<button data-path="{html.escape(json.dumps(path))}" data-file="{html.escape(f)}"'
                   f'{" disabled" if on else ""}>{"採用中" if on else "これにする"}</button>') if path else ''
            cards.append(f'<figure class="{"on" if on else ""}">{media(f, big=True)}'
                         f'<figcaption>{html.escape(f)} {btn}</figcaption></figure>')
        note = NOTES.get((g, k), '')
        sync = '<button class="sync">頭から同時に</button>' if fl[0].endswith('.mp4') else ''
        groups.append(f'<section class="group"><h3>{g}・{html.escape(label)} — {len(fl)} 案 {sync}</h3>'
                      + (f'<p class="note">{html.escape(note)}</p>' if note else '')
                      + f'<div class="row">{"".join(cards)}</div></section>')

    # 全部
    gallery = []
    for g in 'ABCDE':
        items = [f for f in fs if f.startswith(g + '-')]
        gallery.append(f'<h3>{g}（{len(items)}）</h3><div class="grid">'
                       + ''.join(f'<figure id="f-{html.escape(f)}">{media(f)}<figcaption>{html.escape(f)}</figcaption></figure>'
                                 for f in items) + '</div>')

    return f'''<!DOCTYPE html><html lang="ja"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>パック5 確認</title>
<style>
body{{font:15px/1.6 -apple-system,"Hiragino Sans",sans-serif;color:#2B1A12;margin:0;padding:32px 40px 80px;max-width:1200px}}
h1{{font-size:24px;margin:0 0 4px}} h2{{font-size:18px;margin:40px 0 12px;padding-top:12px;border-top:1px solid #e6ddd5}}
h3{{font-size:15px;margin:24px 0 8px}} .lead{{color:#7a6658;margin:0}}
table{{border-collapse:collapse;width:100%}} td{{padding:5px 10px;border-bottom:1px solid #f0e8e1;vertical-align:top}}
.ok{{color:#2f7d32;font-weight:600}} .miss{{color:#c62828;font-weight:600}} .soft{{color:#9e8b7d}}
.note{{color:#7a6658;font-size:13px}} b{{font-size:12px;color:#fff;background:#d4572a;border-radius:4px;padding:1px 6px}}
.row{{display:flex;gap:16px;flex-wrap:wrap}} figure{{margin:0;padding:8px;border:2px solid transparent;border-radius:10px;background:#faf6f2}}
figure.on{{border-color:#d4572a}} figcaption{{font-size:12px;color:#7a6658;margin-top:4px;word-break:break-all}}
.grid{{display:grid;grid-template-columns:repeat(auto-fill,minmax(196px,1fr));gap:10px}}
button{{font:inherit;font-size:13px;padding:4px 12px;border-radius:6px;border:1px solid #2B1A12;background:#fff;cursor:pointer}}
button[disabled]{{background:#d4572a;color:#fff;border-color:#d4572a;cursor:default}}
#msg{{position:fixed;bottom:20px;left:40px;background:#2B1A12;color:#fff;padding:10px 16px;border-radius:8px;display:none}}
video,img{{display:block;border-radius:6px;background:#fff}}
</style></head><body>
<h1>パック5 確認</h1>
<p class="lead">そろい {have}/{need}。「なし」のうち赤は足りないもの、灰色は無くてよいもの。
選ぶと selection.json を書き換えます。アプリに入れるのは、取り込みを流し直してから（Claude に「反映して」）。</p>
<h2>候補が複数あるもの</h2>{"".join(groups)}
<h2>そろい表</h2><table>{"".join(rows)}</table>
<h2>全部（{len(fs)}。動画はマウスを乗せると流れる）</h2>{"".join(gallery)}
<div id="msg"></div>
<script>
const msg = t => {{ const m = document.getElementById('msg'); m.textContent = t; m.style.display = 'block'; setTimeout(() => m.style.display = 'none', 3000) }};
document.querySelectorAll('button[data-file]').forEach(b => b.onclick = async () => {{
  const r = await fetch('/pick', {{method: 'POST', headers: {{'Content-Type': 'application/json'}},
    body: JSON.stringify({{path: JSON.parse(b.dataset.path), file: b.dataset.file}})}});
  if (r.ok) {{ msg('保存しました：' + b.dataset.file); setTimeout(() => location.reload(), 700) }} else msg('保存できませんでした');
}});
document.querySelectorAll('.sync').forEach(b => b.onclick = () => {{
  b.closest('.group').querySelectorAll('video').forEach(v => {{ v.currentTime = 0; v.play() }});
}});
</script></body></html>'''


class H(BaseHTTPRequestHandler):
    def _send(self, code, body, ctype):
        self.send_response(code)
        self.send_header('Content-Type', ctype)
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path in ('/', '/index.html'):
            return self._send(200, page().encode(), 'text/html; charset=utf-8')
        if self.path.startswith('/raw/'):
            name = self.path[5:]
            if name in files():
                ctype = 'video/mp4' if name.endswith('.mp4') else 'image/jpeg'
                return self._send(200, (RAW / name).read_bytes(), ctype)
        self._send(404, b'not found', 'text/plain')

    def do_POST(self):
        if self.path != '/pick':
            return self._send(404, b'', 'text/plain')
        req = json.loads(self.rfile.read(int(self.headers.get('Content-Length', 0))))
        path, f = req.get('path'), req.get('file')
        k = key_of(f or '')
        if not (isinstance(path, list) and f in files() and k and target(*k) == path):
            return self._send(400, b'bad', 'text/plain')
        sel = json.loads(SEL.read_text())
        node = sel
        for p in path[:-1]:
            node = node[p]
        node[path[-1]] = f
        SEL.write_text(json.dumps(sel, ensure_ascii=False, indent=2) + '\n')
        self._send(200, b'ok', 'text/plain')

    def log_message(self, *a):
        pass


if __name__ == '__main__':
    port = int(sys.argv[sys.argv.index('--port') + 1]) if '--port' in sys.argv else 8833
    print(f'http://127.0.0.1:{port}')
    ThreadingHTTPServer(('127.0.0.1', port), H).serve_forever()
