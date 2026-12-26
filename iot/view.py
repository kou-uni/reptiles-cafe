#!/usr/bin/env python3
"""見る口：部屋の温度と、Mac の Web カメラの映像を、iPhone の Safari から見る。

  python3 view.py              # 立てる（この Mac の tailnet の住所 : cages.toml [view] port）
  python3 view.py install      # 常駐させる（launchd。落ちても立ち直る）
  python3 view.py uninstall

決まり（2026-12-12 本人「macのWebカメラからやろう」／12/11「録音や、録画は絶対させないで」）
- 映像は、見ている人がいる間だけ撮る。最後の1人が閉じたら数秒でカメラを止める（カメラのランプが消える）
- 映像はどこにも保存しない（メモリに最新の1枚だけ）。音は取らない（入力は "<カメラ名>:none"）
- 待ち受けはこの Mac の tailnet の住所だけ。相手も tailnet（100.64.0.0/10）だけ通す。Funnel・公開 URL には出さない
- エアコンの欄は「最後に送った命令」。赤外線は届いたか分からないので、エアコンの実際の状態とは書かない
"""
import asyncio, csv, datetime as dt, json, math, os, pathlib, plistlib, re, shutil, subprocess, sys, threading, time, tomllib
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

HERE = pathlib.Path(__file__).resolve().parent
DATA = pathlib.Path(os.environ.get("REPTILES_ENV_DIR", pathlib.Path.home() / "reptiles-env"))
STATE = pathlib.Path.home() / ".local/state/reptiles/aircon.json"
LABEL = "dev.uni.reptiles.view"
PLIST = pathlib.Path.home() / f"Library/LaunchAgents/{LABEL}.plist"
LOG = pathlib.Path.home() / "Library/Logs/reptiles-view.log"
APP = pathlib.Path.home() / "Applications/Reptiles View.app"
JST = dt.timezone(dt.timedelta(hours=9))


def config():
    doc = tomllib.loads((HERE / "cages.toml").read_text(encoding="utf-8"))
    view = {"port": 8831, "fps": 5, "width": 960, "cage": "room", "stale_minutes": 15,
            **doc.get("view", {})}
    # アプリに出す温度計の名前（例：SwitchBot ハブ2）。[[cage]] の source、無ければ name
    cg = next((c for c in doc.get("cage", []) if c.get("id") == view["cage"]), {})
    view["source"] = cg.get("source") or cg.get("name") or ""
    # [[view.camera]] name/label の並び。昔の1台書き（camera = "名前"）も読む
    cams = view.pop("camera", [])
    if isinstance(cams, str):
        cams = [{"name": cams}] if cams else []
    view["cameras"] = [{"name": c.get("name", ""), "kind": c.get("kind", "mac"),
                        "label": c.get("label") or f"カメラ {i + 1}",
                        **({"interval": float(c.get("interval", 5))} if c.get("kind") == "stackchan" else {}),
                        **{k: int(c[k]) for k in ("rotate", "fps") if k in c},   # Tapo：向きと、カメラから受ける速さ
                        **({"scene": c["scene"]} if isinstance(c.get("scene"), dict) else {})}   # /live の背景の差し替え
                       for i, c in enumerate(cams)]
    ac = doc.get("aircon", {})
    view.update(setpoint=ac.get("setpoint"), comfort=[ac.get("on_below", 20.0), ac.get("off_above", 26.0)])
    return view


# ── 温度 ────────────────────────────────────────────

def cage_ids(cfg):
    """いまの温度計と、その前の温度計（[view] history）。2026-12-26 にスタックチャンから SwitchBot へ替えた"""
    return [cfg["cage"], *cfg.get("history", [])]


def _rows(paths, ids):
    """CSV から (時刻, 温度, 湿度)。ids は1つの ID か [いまの, 前の, ...]。
    前の温度計は、いまの温度計が届き始める前の分だけ使う（二つの線が混ざらないように）"""
    ids = [ids] if isinstance(ids, str) else list(ids)
    rows = []
    for p in paths:
        if not p.exists():
            continue
        with p.open(encoding="utf-8") as f:
            for r in csv.DictReader(f):
                if r.get("cage") in ids and r.get("temp_c"):
                    rows.append((dt.datetime.fromisoformat(r["time"]), float(r["temp_c"]),
                                 float(r["humid_pct"]) if r.get("humid_pct") else None, r["cage"]))
    first = min((r[0] for r in rows if r[3] == ids[0]), default=None)
    return sorted(r[:3] for r in rows if r[3] == ids[0] or first is None or r[0] < first)


def readings(cage, now, hours=24, data=DATA):
    """直近 hours 時間の (時刻, 温度, 湿度)。今日と昨日の CSV から。cage は ID か [いまの, 前の, ...]"""
    paths = [data / f"{day:%Y-%m-%d}.csv" for day in (now - dt.timedelta(days=1), now)]
    return [r for r in _rows(paths, cage) if dt.timedelta(0) <= now - r[0] <= dt.timedelta(hours=hours)]


def day_rows(cage, day, data=DATA):
    """その日（JST）の (時刻, 温度, 湿度)。cage は ID か [いまの, 前の, ...]"""
    return _rows([data / f"{day:%Y-%m-%d}.csv"], cage)


def days(data=DATA):
    """記録がある日（古い順）"""
    return sorted(p.stem for p in data.glob("????-??-??.csv"))


def thin(rows, minutes=10, col=1):
    """minutes 分ごとに平均して、グラフの点を減らす。返り値は [(時刻, 値)]。col=2 で湿度"""
    out, bucket, key = [], [], None
    for row in rows:
        t, c = row[0], row[col]
        if c is None:
            continue
        k = int(t.timestamp() // (minutes * 60))
        if bucket and k != key:
            out.append((bucket[0][0], round(sum(x[1] for x in bucket) / len(bucket), 2)))
            bucket = []
        key = k
        bucket.append((t, c))
    if bucket:
        out.append((bucket[0][0], round(sum(x[1] for x in bucket) / len(bucket), 2)))
    return out


def aircon_line(state, setpoint):
    """エアコンの欄の1行。最後に送った命令だけを書く。設定温度は本人が選んだもの（状態）が先"""
    setpoint = state.get("setpoint") or setpoint
    mode, sent = state.get("mode"), state.get("sent")
    at = dt.datetime.fromtimestamp(sent, JST).strftime("%-m/%-d %H:%M") if sent else ""
    if mode == "heat":
        return f"暖房 {setpoint}℃ の命令を送った（{at}）"
    if mode == "off":
        return f"止める命令を送った（{at}）"
    return "こちらからは命令を送っていない"


def extremes(rows):
    """いちばん低い／高い（温度と湿度）"""
    if not rows:
        return {}
    mark = lambda r, col: {"temp": r[col], "at": r[0].strftime("%H:%M")}
    out = {"low": mark(min(rows, key=lambda r: r[1]), 1), "high": mark(max(rows, key=lambda r: r[1]), 1)}
    hs = [r for r in rows if r[2] is not None]
    if hs:
        out.update(humid_low=mark(min(hs, key=lambda r: r[2]), 2), humid_high=mark(max(hs, key=lambda r: r[2]), 2))
    return out


def aircon_events(since, events_path=None):
    sys.path.insert(0, str(HERE))
    import aircon
    return aircon.events(since, path=events_path)


def env_payload(cfg, now=None, data=DATA, state_path=STATE, events_path=None):
    now = now or dt.datetime.now(JST)
    rows = readings(cage_ids(cfg), now, data=data)
    try:
        state = json.loads(state_path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        state = {}
    lo, hi = cfg["comfort"]
    out = {"now": now.isoformat(), "stale_minutes": cfg["stale_minutes"], "comfort": cfg["comfort"],
           "aircon": aircon_line(state, cfg["setpoint"]), "latest": None, "series": [],
           "source": cfg.get("source") or None,   # 温度計の名前（アプリの「部屋 · SwitchBot ハブ2」）
           "setpoint": state.get("setpoint") or cfg["setpoint"],
           "setpoint_range": [math.ceil(lo), math.floor(hi)]}   # aircon.setpoint_range と同じ幅
    # 送った命令の記録（直近7日、新しい順）と、記録がある日。series は昔のアプリのため [時刻, 温度] のまま
    evs = aircon_events(now.timestamp() - 7 * 86400, events_path)
    out.update(events=evs[::-1][:40], days=days(data), humid_series=[])
    if rows:
        t, c, h = rows[-1]
        out.update(latest={"temp": c, "humid": h, "age_min": round((now - t).total_seconds() / 60)},
                   series=[[int(t.timestamp()), c] for t, c in thin(rows)],
                   humid_series=[[int(t.timestamp()), h] for t, h in thin(rows, col=2)], **extremes(rows))
    return out


def day_payload(cfg, day, data=DATA, events_path=None):
    """過去の1日（/day/2026-12-11.json）。温度・湿度の線と、その日に送った命令"""
    rows = day_rows(cage_ids(cfg), day, data)
    start = dt.datetime.combine(day, dt.time(), JST).timestamp()
    evs = [e for e in aircon_events(start, events_path) if e["t"] < start + 86400]
    return {"date": day.isoformat(), "comfort": cfg["comfort"],
            "series": [[int(t.timestamp()), c] for t, c in thin(rows)],
            "humid_series": [[int(t.timestamp()), h] for t, h in thin(rows, col=2)],
            "events": evs, **extremes(rows)}


# ── 子たち ──────────────────────────────────────────

REPO = HERE.parent
KINDS = {"feed": "ごはん", "poop": "フン", "refuse": "食べなかった", "urate": "尿酸", "shed": "脱皮", "weight": "体重",
         "note": "メモ"}
APP_KINDS = {"feed", "poop", "refuse"}   # アプリのワンタップで書けるもの


def front(path):
    """animals/<id>.md の先頭（--- の間）を辞書に"""
    out, lines = {}, path.read_text(encoding="utf-8").splitlines()
    if lines[:1] == ["---"]:
        for ln in lines[1:]:
            if ln == "---":
                break
            k, _, v = ln.partition(":")
            out[k.strip()] = v.strip()
    return out


def log_rows(repo, animal_id):
    log = repo / "log" / f"{animal_id}.csv"
    if not log.exists():
        return []
    with log.open(encoding="utf-8") as f:
        return [r for r in csv.DictReader(f) if r.get("date") and r.get("kind") != "kind"]


def is_loose(note):
    """フンの note が「ゆるい」か。「下痢ではなかった」は、ふつうに数える"""
    n = (note or "").strip()
    if re.search(r"下痢(では|じゃ)な", n):
        return False
    return n.startswith("下痢") or any(w in n for w in ("ゆるい", "軟便", "下痢気味"))


def poop_streak(rows):
    """いちばん新しいフンから数えて、ふつうが何回続いているか"""
    n = 0
    for r in reversed(sorted(rows, key=lambda r: r["date"])):
        if r.get("kind") != "poop":
            continue
        if is_loose(r.get("note", "")):
            break
        n += 1
    return n


def celebrates(streak):
    """お祝いする回数：3・5・7、そのあとは10回ごと"""
    return streak in (3, 5, 7) or (streak >= 10 and streak % 10 == 0)


def animals(repo=REPO):
    """名前・種と、記録の新しい順に3件（recent）と12件（history）。記録は log/<id>.csv（本人の言葉そのまま）"""
    out = []
    for p in sorted((repo / "animals").glob("*.md")):
        if p.name.startswith(("_", "README")):
            continue
        meta = front(p)
        rows = log_rows(repo, meta.get("id", p.stem))
        newest = [{"date": r["date"], "kind": r["kind"], "label": KINDS.get(r["kind"], r["kind"]),
                   "note": r.get("note", ""), "value": r.get("value", ""), "unit": r.get("unit", "")}
                  for r in reversed(sorted(rows, key=lambda r: r["date"]))]   # 日付順（同じ日は後に書いた行が新しい）
        out.append({"id": meta.get("id", p.stem), "name": meta.get("name", ""),
                    "species": meta.get("species", "").split(" / ")[0], "recent": newest[:3],
                    "history": newest[:12], "streak": poop_streak(rows)})
    return out


def write_log(repo, animal_id, kind, loose=False, today=None):
    """アプリのワンタップを1行足す。日付だけ書く（時刻は書かない：家にいる時間帯が読めてしまうので）。
    返り値は (書いた行, その子の新しい様子)。知らない子・知らない kind は ValueError"""
    if kind not in APP_KINDS:
        raise ValueError(kind)
    if animal_id not in {a["id"] for a in animals(repo)}:
        raise ValueError(animal_id)
    note = {"feed": "（アプリ）", "refuse": "食べなかった（アプリ）",
            "poop": "ゆるい（アプリ）" if loose else "ふつう（アプリ）"}[kind]
    line = f"{(today or dt.date.today()).isoformat()},{kind},,,{note}"
    log = repo / "log" / f"{animal_id}.csv"
    with WRITE_LOCK:
        text = log.read_text(encoding="utf-8") if log.exists() else "date,kind,value,unit,note\n"
        if not text.endswith("\n"):
            text += "\n"
        log.write_text(text + line + "\n", encoding="utf-8")
    return line, next(a for a in animals(repo) if a["id"] == animal_id)


def undo_log(repo, animal_id, line):
    """直前にアプリが足した1行を取り消す。いちばん最後の行が同じときだけ"""
    log = repo / "log" / f"{animal_id}.csv"
    with WRITE_LOCK:
        text = log.read_text(encoding="utf-8") if log.exists() else ""
        if not line or not text.endswith(line + "\n"):
            return False, None
        log.write_text(text[: -len(line) - 1], encoding="utf-8")
    return True, next(a for a in animals(repo) if a["id"] == animal_id)


WRITE_LOCK = threading.Lock()
_sync = {"timer": None}


def sync_later(repo=REPO, delay=90):
    """記録は少し待ってから commit + push（取り消しが続いても1回で済むように）"""
    with WRITE_LOCK:
        if _sync["timer"]:
            _sync["timer"].cancel()
        t = threading.Timer(delay, sync_logs, args=(repo,))
        t.daemon = True
        _sync["timer"] = t
        t.start()


def sync_logs(repo=REPO, run=subprocess.run):
    """log/*.csv だけを commit して push。失敗しても次の記録でまた試す"""
    logs = sorted(str(p.relative_to(repo)) for p in (repo / "log").glob("*.csv"))
    git = ["git", "-C", str(repo)]
    try:
        if run(git + ["diff", "--quiet", "--", *logs], timeout=20).returncode != 0:
            run(git + ["commit", "-q", "-m", "世話の記録（アプリから）", "--", *logs], timeout=20, check=True)
        run(git + ["push", "-q"], timeout=60, check=True)
        print("記録を push した", flush=True)
    except (subprocess.SubprocessError, OSError) as e:
        print(f"記録の push に失敗（次の記録でまた試す）: {e}", flush=True)


# ── カメラ ──────────────────────────────────────────

def split_jpegs(buf):
    """つながった JPEG の列から、できあがった1枚ずつと、残り（途中の1枚）を返す"""
    frames = []
    while True:
        s = buf.find(b"\xff\xd8")
        if s < 0:
            return frames, b""
        e = buf.find(b"\xff\xd9", s + 2)
        if e < 0:
            return frames, buf[s:]
        frames.append(buf[s:e + 2])
        buf = buf[e + 2:]


GRID = 128   # 寄った所の目（1/128）。少し動かしただけで切り出しを立て直さない


def crop_box(text):
    """?crop=x,y,w,h（0〜1。元の映像の中の、見えている所）を、目にそろえた整数4つ（x, y, w, h）にする。
    読めなければ None。見えている所が必ず入るよう外へ広げてそろえ、1/16 より小さければ 1/16 まで広げる"""
    try:
        x, y, w, h = (float(v) for v in text.split(","))
    except ValueError:
        return None
    if not all(map(math.isfinite, (x, y, w, h))) or w <= 0 or h <= 0:
        return None
    least, one = GRID // 16, lambda v: min(1.0, max(0.0, v))

    def span(a, b):
        a, b = math.floor(one(a) * GRID), math.ceil(one(b) * GRID)
        if b - a < least:
            a = max(0, min(GRID - least, (a + b) // 2 - least // 2))
            b = a + least
        return a, b - a

    (bx, bw), (by, bh) = span(x, x + w), span(y, y + h)
    return bx, by, bw, bh


def crop_filter(box, most=1280):
    """寄った所を、元の細かさのまま切り出す（幅 most を超えるときだけ縮める。広げはしない）"""
    x, y, w, h = (f"{v / GRID:.7f}" for v in box)
    return (f"crop=w=trunc(iw*{w}/2)*2:h=trunc(ih*{h}/2)*2:x=trunc(iw*{x}):y=trunc(ih*{y}),"
            f"scale=w='min(iw,{most})':h=-2")


class Camera:
    """見ている人がいる間だけ ffmpeg を動かす。最新の1枚だけをメモリに持つ

    sharp なカメラ（Tapo）は、元の大きさのまま受けて、見る形（アプリ用に縮める・寄った所を切り出す）は
    view() が手元で作る。寄っても粗くならず、カメラとのつなぎは何か所見ても1本のまま
    """

    sharp = False
    CROPS = 3   # 切り出しを同時に持つ数の上限（見るのは1人の想定。寄り直すと前のは数秒で止まる）
    LIVE = 1920   # ライブ（/live）の幅。元は 2304。大きな画面に全面で出しても粗く見えない所まで

    def __init__(self, name, fps, width, idle=5.0):
        self.name, self.fps, self.width, self.idle = name, fps, width, idle
        self.view_fps = fps   # アプリに渡す速さ。カメラから速く受けるとき（ライブ用）も、アプリには間引いて渡す
        self.cond = threading.Condition()
        self.frame, self.seq, self.viewers, self.proc, self.error, self.left = None, 0, 0, None, "", 0.0
        self.stopped = None   # こちらで止めた ffmpeg（止めたときの終わり方はエラーにしない）
        self.views = {}       # sharp のとき：見る形（ffmpeg の -vf）→ Cut

    def cmd(self):
        ffmpeg = shutil.which("ffmpeg") or "/opt/homebrew/bin/ffmpeg"
        return [ffmpeg, "-hide_banner", "-loglevel", "error", "-f", "avfoundation", "-framerate", "30",
                "-i", f"{self.name}:none",   # :none ＝ 音は取らない
                "-vf", f"fps={self.fps},scale={self.width}:-2", "-f", "image2pipe", "-vcodec", "mjpeg",
                "-q:v", "6", "-"]

    def explain(self, err):
        """ffmpeg の失敗を、アプリに出す日本語に直す。直せないものは None（英語の1行をそのまま出す）"""
        return None

    def running(self):
        return self.proc is not None and self.proc.poll() is None

    def problem(self):
        """アプリに出す理由。カメラ側のものが先、手元の切り出しのものが後"""
        return self.error or next((v.error for v in list(self.views.values()) if v.error), "")

    def view(self, box=None, live=False):
        """見る口。box は crop_box() の目（None ＝ いつもの絵）。live はケージの代わりに全面で出す絵
        （大きく・カメラから受けた速さのまま）。sharp でないカメラは、自分そのものを返し、
        切り出しは断る（None）。切り出しが多すぎるときも None"""
        if not self.sharp:
            return None if box else self
        if box:
            vf, quality = crop_filter(box), 5
        elif live:
            vf, quality = f"scale='min(iw,{self.LIVE})':-2", 5
        else:
            vf, quality = f"scale={self.width}:-2", 6
        every = 0.0 if live or self.view_fps >= self.fps else 1 / self.view_fps
        with self.cond:
            for k in [k for k, v in self.views.items() if v.left and not v.viewers and not v.running()]:
                del self.views[k]   # 使い終わって止まった口は捨てる（作ったばかりで、まだ誰も入っていない口は残す）
            if vf not in self.views:
                if box and sum(k.startswith("crop=") for k in self.views) >= self.CROPS:
                    return None
                self.views[vf] = Cut(self, vf, quality=quality, every=every)
            return self.views[vf]

    def join(self):
        with self.cond:
            self.viewers += 1
            if not self.running():
                self.error, self.frame = "", None
                self.proc = self._start()

    def _start(self):
        proc = subprocess.Popen(self.cmd(), stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        threading.Thread(target=self._read, args=(proc,), daemon=True).start()
        return proc

    def leave(self):
        with self.cond:
            self.viewers -= 1
            if self.viewers == 0:
                self.left = time.time()
                threading.Timer(self.idle, self._stop_if_idle).start()

    def _stop_if_idle(self):
        with self.cond:
            if self.viewers == 0 and self.running() and time.time() - self.left >= self.idle - 0.1:
                proc, self.frame, self.stopped = self.proc, None, self.proc
                proc.terminate()
                # カメラの許可待ちなどで固まった ffmpeg は TERM で止まらない（12/12 実測）。2秒で KILL
                threading.Timer(2.0, lambda: proc.poll() is None and proc.kill()).start()

    def _read(self, proc):
        buf = b""
        while True:
            chunk = proc.stdout.read1(65536)
            if not chunk:
                break
            frames, buf = split_jpegs(buf + chunk)
            if frames:
                with self.cond:
                    self.frame, self.seq = frames[-1], self.seq + 1
                    self.cond.notify_all()
        err = proc.stderr.read().decode("utf-8", "replace").strip()
        with self.cond:
            if proc.wait() != 0 and proc is not self.stopped and err:
                lines = err.splitlines()
                line = next((l for l in reversed(lines) if "rror" in l), lines[-1])
                self.error = self.explain(err) or re.sub(r"rtsp://\S+", "rtsp://…", line)[:200]   # カメラのアカウントを文に出さない
            self.cond.notify_all()

    def frames(self, timeout=10.0):
        seen = self.seq
        while True:
            with self.cond:
                self.cond.wait_for(lambda: self.seq != seen or not self.running(), timeout)
                if self.seq == seen:
                    if self.running() and not self.error:
                        # 開けたのに1枚も来ない（12/12 Dell WB7022 で実測。AVFoundation 直でも 0 枚）
                        self.error = "映像が届いていない"
                    return   # 映像が来ない／カメラが止まった
                seen, f = self.seq, self.frame
            yield f


class Cut(Camera):
    """sharp なカメラの見る口：カメラから受けた元の大きさの1枚を、手元の ffmpeg で縮める・切り出す。
    何人が・何か所を見ても、カメラとのつなぎは1本（Tapo は高画質の同時視聴が2本までという報告がある。
    Tapo アプリで見ている分も数に入る。コミュニティの報告で、公式の数字ではない）"""

    def __init__(self, src, vf, quality=6, every=0.0):
        super().__init__(src.name, src.fps, src.width, idle=src.idle * 0.4)   # カメラより先に止まる
        self.src, self.vf, self.quality = src, vf, quality
        self.every = every   # この秒数に1枚だけ渡す（0 ＝ 来た分を全部）

    def cmd(self):
        ffmpeg = shutil.which("ffmpeg") or "/opt/homebrew/bin/ffmpeg"
        # probesize を小さく：既定（5MB）だと、1枚目が出るまで数秒ためこむ
        return [ffmpeg, "-hide_banner", "-loglevel", "error", "-probesize", "32", "-analyzeduration", "0",
                "-f", "mjpeg", "-i", "pipe:0", "-vf", self.vf, "-fps_mode", "passthrough",
                "-f", "image2pipe", "-vcodec", "mjpeg", "-q:v", str(self.quality), "-"]

    def join(self):
        self.src.join()
        if not self.src.running() and self.src.error:   # カメラにつながらない（理由は src.error がアプリに出る）
            with self.cond:
                self.viewers += 1
            return
        super().join()

    def leave(self):
        super().leave()
        self.src.leave()

    def _start(self):
        proc = subprocess.Popen(self.cmd(), stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        threading.Thread(target=self._read, args=(proc,), daemon=True).start()
        threading.Thread(target=self._feed, args=(proc,), daemon=True).start()
        return proc

    def _feed(self, proc):
        """カメラの新しい1枚を、切り出しの ffmpeg に渡す。カメラが止まったら閉じる（こちらで止めた扱い）"""
        last = 0.0
        try:
            for f in self.src.frames():
                if proc.poll() is not None:
                    return
                now = time.monotonic()
                if self.every and now - last < self.every * 0.8:   # 間引く（0.8 ＝ 届く間隔のゆらぎで落としすぎない）
                    continue
                last = now
                proc.stdin.write(f)
                proc.stdin.flush()
        except OSError:   # 切り出しの側が先に止まった
            return
        finally:
            with self.cond:
                if proc.poll() is None:
                    self.stopped = proc
            try:
                proc.stdin.close()
            except OSError:
                pass


class StackchanCamera:
    """スタックチャンのカメラ（2026-12-12 本人「stackchanのカメラから見えるようにして」）。

    見ている人がいる間だけ take_photo を回す（既定5秒に1枚。12/12 本人「５秒に１枚でいいです」）。首は動かさない。
    写真は gateway のメモリに数秒だけ置かれ、ここで1回だけ受け取って捨てる。ディスクには書かない。
    gateway が「ファイルに保存した」と返してきたら（mem:// でなければ）受け取らずに止める。
    """

    CAPTURE = "http://127.0.0.1:8776/capture/"
    sharp = False   # 640x480 を5秒に1枚。寄るときはアプリの中で大きくするだけ

    def __init__(self, interval=5.0, idle=5.0):
        self.name, self.interval, self.idle = "stackchan", interval, idle
        self.cond = threading.Condition()
        self.frame, self.seq, self.viewers, self.error, self.left = None, 0, 0, "", 0.0
        self.worker = None

    def running(self):
        return self.worker is not None and self.worker.is_alive()

    def problem(self):
        return self.error

    def view(self, box=None, live=False):   # live は Tapo 用（スタックチャンは同じ絵を出す）
        return None if box else self

    def join(self):
        with self.cond:
            self.viewers += 1
            if not self.running():
                self.error, self.frame = "", None
                self.worker = threading.Thread(target=self._run, daemon=True)
                self.worker.start()

    def leave(self):
        with self.cond:
            self.viewers -= 1
            if self.viewers == 0:
                self.left = time.time()

    def _wanted(self):
        with self.cond:
            return self.viewers > 0 or time.time() - self.left < self.idle

    def _run(self):
        try:
            asyncio.run(self._loop())
        except Exception as e:   # gateway が落ちている・スタックチャンがつながっていない
            with self.cond:
                self.error = f"スタックチャンから届かない（{str(e)[:120] or type(e).__name__}）"
        finally:
            with self.cond:
                self.frame = None
                self.cond.notify_all()

    async def _loop(self):
        import urllib.request
        sys.path.insert(0, str(HERE))
        from stackchan_link import Link
        fetch = lambda cid: urllib.request.urlopen(self.CAPTURE + cid, timeout=5).read()
        async with Link() as s:
            while self._wanted():
                t0 = time.monotonic()
                r = await s.call("take_photo", question="")
                path = r.get("image_path", "")
                if not path.startswith("mem://"):
                    raise RuntimeError(r.get("error") or "写真が保存される設定になっている")
                jpeg = await asyncio.to_thread(fetch, path[len("mem://"):])
                with self.cond:
                    self.frame, self.seq = jpeg, self.seq + 1
                    self.cond.notify_all()
                await asyncio.sleep(max(0.0, self.interval - (time.monotonic() - t0)))

    def frames(self, timeout=None):
        return Camera.frames(self, timeout or self.interval + 10)


class TapoCamera(Camera):
    """Wi-Fi の見守りカメラ Tapo（C110。2026-12-12 本人「このWiFi NWに、tapoC110を設定できた」）。

    住所とカメラのアカウントは、本人が ~/.config/reptiles/tapo に書く（host= / user= / password= の3行、600）。
    リポジトリにもエラーの文にも出さない。RTSP で映像の道だけを頼む（allowed_media_types video ＝ 音は送らせない）。
    見ている人がいる間だけ ffmpeg を動かし、最新の1枚だけをメモリに持つ（保存しない）のは Camera と同じ
    """

    SECRET = pathlib.Path.home() / ".config/reptiles/tapo"
    sharp = True   # 元の映像は 2304×1296。アプリ用の 960 幅に縮めるのも、寄った所の切り出しも Cut がやる

    def __init__(self, fps, width, stream="stream1", secret=None, rotate=0, view_fps=None):
        super().__init__("tapo", fps, width)
        self.stream, self.secret = stream, pathlib.Path(secret) if secret else self.SECRET
        if rotate % 360 not in TURN:
            raise ValueError(f"rotate は 0・90・180・270 のどれか（{rotate} が来た）")
        self.turn, self.view_fps = TURN[rotate % 360], view_fps or fps

    def url(self):
        from urllib.parse import quote
        kv = dict(l.split("=", 1) for l in self.secret.read_text(encoding="utf-8").splitlines() if "=" in l)
        user, pw, host = (kv.get(k, "").strip() for k in ("user", "password", "host"))
        if not (user and pw and host):
            raise ValueError("host / user / password のどれかが空")
        return f"rtsp://{quote(user, safe='')}:{quote(pw, safe='')}@{host}:554/{self.stream}"

    def cmd(self):
        ffmpeg = shutil.which("ffmpeg") or "/opt/homebrew/bin/ffmpeg"
        # -timeout 5秒：IP が違うと、無いと1分以上つなぎに行ったまま黙る（5秒で「届かない」と出す。12/13 実測 4秒で終わる）
        return [ffmpeg, "-hide_banner", "-loglevel", "error", "-rtsp_transport", "tcp", "-timeout", "5000000",
                "-allowed_media_types", "video", "-i", self.url(), "-an",
                "-vf", ",".join(filter(None, (f"fps={self.fps}", self.turn))),   # 向きはここで直す（アプリも /live も同じ向き）
                "-f", "image2pipe", "-vcodec", "mjpeg", "-q:v", "3", "-"]   # 元の大きさのまま

    # 見る人（アプリ）が、どこを直せばいいかまで分かる文にする。手順は docs/setup/tapo.md
    HINTS = (("401", "カメラのアカウント名かパスワードが違う（Tapo アプリの「カメラのアカウント」と同じにする）"),
             ("timed out", "カメラに届かない（IP が違うか、Mac と別のネットワークにいる）"),
             ("No route to host", "カメラに届かない（IP が違うか、Mac と別のネットワークにいる）"),
             ("Connection refused", "その IP に映像の口が無い（IP が別の機械か、カメラ側で RTSP が止まっている）"))

    def explain(self, err):
        return next((hint for key, hint in self.HINTS if key in err), None)

    def join(self):
        try:
            self.url()
        except (OSError, ValueError):
            with self.cond:
                self.viewers += 1
                self.error = "Tapo の住所とアカウントが、まだ Mac に入っていない"
            return
        super().join()


def make_camera(c, cfg):
    if c["kind"] == "stackchan":
        return StackchanCamera(interval=c.get("interval", 5.0))
    if c["kind"] == "tapo":
        return TapoCamera(c.get("fps", cfg["fps"]), cfg["width"], stream=c.get("stream", "stream1"),
                          rotate=c.get("rotate", 0), view_fps=cfg["fps"])
    return Camera(c["name"], cfg["fps"], cfg["width"])


def live_camera(cfg, text=None):
    """/live が映すカメラの番号。/live/<n> はその番号、/live だけなら Tapo（無ければ 0 番）。無ければ None。
    カメラの並びが変わっても /live の URL は Tapo のまま（ケージの代わりの画面に書いた URL を直さずに済む）"""
    cams = cfg["cameras"]
    if text is not None:
        return int(text) if int(text) < len(cams) else None
    return next((i for i, c in enumerate(cams) if c["kind"] == "tapo"), 0 if cams else None)


def live_scene(cfg):
    """/live の形（scene）だけ、開くたびに cages.toml から読み直す。形を直したら、常駐を入れ直さずに次に開いた時から効く
    （2026-12-26：起動時の形のまま出していて、直した型・時刻の切り取りがアプリに届いていなかった）。
    カメラの並びは起動時のまま（映像の口は起動時に作るため）。名前・種類・表示名が合うカメラの scene だけ差し替え、読めなければ起動時のまま。
    名前だけで合わせない：Tapo もスタックチャンも name を書いておらず、どちらも "" で、背景の無いほうで上書きされた（12/26）"""
    key = lambda c: (c.get("name"), c.get("kind"), c.get("label"))
    try:
        new = {key(c): c for c in config()["cameras"]}
    except (OSError, ValueError):   # 書きかけの toml など
        return cfg
    cams = [{**c, "scene": new[key(c)].get("scene")} if key(c) in new else c for c in cfg["cameras"]]
    return {**cfg, "cameras": cams}


def live_page(cfg, n):
    """/live の中身。映すカメラの番号と、背景の差し替え（cages.toml の scene。無ければ null＝差し替えない）を埋める"""
    scene = json.dumps(cfg["cameras"][n].get("scene")).replace("<", "\\u003c")
    return LIVE_PAGE.read_text(encoding="utf-8").replace("__CAM__", str(n)).replace("__SCENE__", scene)


# ── 待ち受け ────────────────────────────────────────

def tailnet_ip():
    out = subprocess.run(["/sbin/ifconfig"], capture_output=True, text=True).stdout
    for ip, second in re.findall(r"inet (100\.(\d+)\.\d+\.\d+)", out):
        if 64 <= int(second) <= 127:
            return ip
    return None


def in_tailnet(ip):
    p = ip.split(".")
    return len(p) == 4 and p[0] == "100" and p[1].isdigit() and 64 <= int(p[1]) <= 127


PAGE = HERE / "view.html"
LIVE_PAGE = HERE / "live.html"   # ケージの代わりに、大きな画面へ全面で映す
BACKDROP = HERE / "backdrop"     # /live の背景に敷く写真（出どころと利用条件は backdrop/README.md）
TURN = {0: "", 90: "transpose=clock", 180: "hflip,vflip", 270: "transpose=cclock"}   # cages.toml の rotate
AIRCON_LOCK = threading.Lock()


def aircon_run(cmd, setpoint=None):
    sys.path.insert(0, str(HERE))
    import aircon
    return aircon.run(cmd, setpoint=setpoint, by="app")


def light_mod():
    sys.path.insert(0, str(HERE))
    import light
    return light


def light_remotes():
    """Hub に登録した赤外線リモコンの一覧（照明を選んでもらうため）。照明らしいものを先に"""
    sys.path.insert(0, str(HERE))
    import switchbot
    out = [{"id": d.get("deviceId", ""), "name": d.get("deviceName", ""), "type": d.get("remoteType", "")}
           for d in switchbot.remotes()]
    return sorted(out, key=lambda r: ("light" not in r["type"].lower(), r["name"]))


def light_register(dev_id, remotes=light_remotes, cfg=None):
    """選んだリモコンを照明として置く（ID だけ。鍵ではない）。Hub に無い ID は断る"""
    cfg = cfg or light_mod().config()
    if not dev_id or dev_id not in {r["id"] for r in remotes()}:
        return False, "その照明は Hub に見つかりません"
    p = pathlib.Path(cfg["device_id_file"]).expanduser()
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(dev_id + "\n", encoding="utf-8")
    return True, "照明を登録しました"


def light_watch(interval=30):
    """つけた照明を、決めた時刻に消す。見る口が落ちて立ち直っても、時刻は状態にあるので消し忘れない"""
    def loop():
        while True:
            try:
                lt = light_mod()
                if lt.due():
                    with AIRCON_LOCK:
                        ok, msg = lt.run("off", by="auto")
                    print("light auto-off:", msg, flush=True)
            except Exception as e:   # 見張りは止めない
                print("light watch:", type(e).__name__, e, flush=True)
            time.sleep(interval)
    threading.Thread(target=loop, daemon=True).start()


def make_handler(cfg, cameras):
    class H(BaseHTTPRequestHandler):
        def log_message(self, *a):
            pass

        def send(self, code, body, ctype, cache="no-store"):
            self.send_response(code)
            self.send_header("Content-Type", ctype)
            self.send_header("Cache-Control", cache)
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def do_GET(self):
            if not in_tailnet(self.client_address[0]):
                return self.send(403, b"tailnet only", "text/plain")
            path = self.path.split("?")[0]
            if path == "/":
                return self.send(200, PAGE.read_bytes(), "text/html; charset=utf-8")
            if path == "/env.json":
                body = dict(env_payload(cfg), light=light_mod().payload(), cameras=[
                    {"id": i, "label": c["label"], "live": cam.running(), "error": cam.problem(), "sharp": cam.sharp,
                     "scene": bool(c.get("scene"))}   # scene ＝ /live/<id> で背景を差し替えて見られる（アプリの「バーチャル」）
                    for i, (c, cam) in enumerate(zip(cfg["cameras"], cameras))])
                return self.send(200, json.dumps(body, ensure_ascii=False).encode(), "application/json")
            if path == "/animals.json":
                return self.send(200, json.dumps(animals(), ensure_ascii=False).encode(), "application/json")
            if path == "/light/remotes":
                try:
                    body = {"ok": True, "remotes": light_remotes(), "current": light_mod().device(light_mod().config())}
                except Exception as e:   # API に届かない・鍵が無い
                    body = {"ok": False, "message": f"Hub の一覧を読めませんでした（{type(e).__name__}）", "remotes": []}
                return self.send(200, json.dumps(body, ensure_ascii=False).encode(), "application/json")
            m = re.fullmatch(r"/day/(\d{4}-\d{2}-\d{2})\.json", path)
            if m:
                try:
                    day = dt.date.fromisoformat(m.group(1))
                except ValueError:
                    return self.send(404, b"not found", "text/plain")
                return self.send(200, json.dumps(day_payload(cfg, day), ensure_ascii=False).encode(),
                                 "application/json")
            m = re.fullmatch(r"/live/backdrop/([a-z0-9-]+\.jpg)", path)   # /live の背景に敷く写真（iot/backdrop/）
            if m and (BACKDROP / m.group(1)).is_file():
                return self.send(200, (BACKDROP / m.group(1)).read_bytes(), "image/jpeg", "max-age=86400")
            m = re.fullmatch(r"/live(?:/(\d+))?/?", path)   # ケージの代わりの全面ページ（/live は Tapo）
            if m:
                n = live_camera(cfg, m.group(1))
                if n is None:
                    return self.send(404, b"no camera", "text/plain")
                return self.send(200, live_page(live_scene(cfg), n).encode(), "text/html; charset=utf-8")
            m = re.fullmatch(r"/cam(?:/(\d+))?\.mjpg", path)   # /cam/0.mjpg（/cam.mjpg は 0 番）
            if m and int(m.group(1) or 0) < len(cameras):
                # ?crop=x,y,w,h ＝ 寄った所だけを元の細かさで（sharp なカメラだけ。それ以外・読めない値は 404）
                # ?look=live ＝ /live 用（大きく・間引かない）
                # ?as=bytes ＝ 中身は同じで、種類だけ「ただのバイト列」と名乗る。iPhone・Mac の通信（CFNetwork）は
                #   multipart/x-mixed-replace を勝手に1枚ずつの応答に分けるので、Safari とアプリの中の /live は
                #   fetch で続けて読めず、映らなかった（12/20 に見つけた）。ページは JPEG の区切りで切るので、名前は要らない
                q = parse_qs(urlsplit(self.path).query)
                crop, live = q.get("crop"), q.get("look") == ["live"]
                box = crop_box(crop[0]) if crop else None
                look = cameras[int(m.group(1) or 0)].view(box, live=live) if box or not crop else None
                return (self.stream(look, q.get("as") == ["bytes"]) if look
                        else self.send(404, b"no crop", "text/plain"))
            self.send(404, b"not found", "text/plain")

        def do_POST(self):
            """エアコンを手で：{"cmd": "heat"|"off"}。判断と送信は aircon.py（26℃超なら暖房は断る）"""
            if not in_tailnet(self.client_address[0]):
                return self.send(403, b"tailnet only", "text/plain")
            route = self.path.split("?")[0]
            if route == "/light":
                return self.light()
            if route == "/light/register":
                ok, msg = light_register(self.json_body().get("id"))
                body = {"ok": ok, "message": msg, "light": light_mod().payload()}
                return self.send(200, json.dumps(body, ensure_ascii=False).encode(), "application/json")
            if route in ("/log", "/log/undo"):
                return self.log(route == "/log/undo")
            if route != "/aircon":
                return self.send(404, b"not found", "text/plain")
            try:
                n = min(int(self.headers.get("Content-Length") or 0), 1024)
                req = json.loads(self.rfile.read(n) or b"{}")
                cmd, sp = req.get("cmd"), req.get("setpoint")
                sp = int(sp) if sp is not None else None
            except (ValueError, TypeError, AttributeError):
                cmd = sp = None
            if cmd not in ("heat", "off"):
                return self.send(400, json.dumps({"ok": False, "message": "cmd は heat か off"}).encode(),
                                 "application/json")
            with AIRCON_LOCK:
                msg = aircon_run(cmd, sp)
            env = env_payload(cfg)
            body = {"ok": not (msg or "").startswith("⚠️"), "message": msg or "", "aircon": env["aircon"],
                    "setpoint": env["setpoint"]}
            self.send(200, json.dumps(body, ensure_ascii=False).encode(), "application/json")

        def json_body(self):
            try:
                n = min(int(self.headers.get("Content-Length") or 0), 1024)
                d = json.loads(self.rfile.read(n) or b"{}")
                return d if isinstance(d, dict) else {}
            except (ValueError, TypeError):
                return {}

        def log(self, undo):
            """ワンタップ記録：{"animal", "kind": feed|poop|refuse, "loose"}。取り消し：{"animal", "line"}"""
            req = self.json_body()
            aid = str(req.get("animal") or "")
            try:
                if undo:
                    ok, a = undo_log(REPO, aid, str(req.get("line") or ""))
                    body = {"ok": ok, "message": "取り消しました" if ok else "取り消せませんでした", "animal": a}
                else:
                    line, a = write_log(REPO, aid, str(req.get("kind") or ""), bool(req.get("loose")))
                    body = {"ok": True, "message": "記録しました", "line": line, "animal": a,
                            "celebrate": req.get("kind") == "poop" and not req.get("loose") and celebrates(a["streak"])}
            except ValueError:
                return self.send(400, json.dumps({"ok": False, "message": "知らない子か、知らない記録です"},
                                                 ensure_ascii=False).encode(), "application/json")
            if body["ok"]:
                sync_later()
            self.send(200, json.dumps(body, ensure_ascii=False).encode(), "application/json")

        def light(self):
            """照明を手で：{"cmd": "on"|"off"}。つけたら auto_off_minutes 分で自動で消える"""
            try:
                n = min(int(self.headers.get("Content-Length") or 0), 1024)
                cmd = json.loads(self.rfile.read(n) or b"{}").get("cmd")
            except (ValueError, TypeError, AttributeError):
                cmd = None
            if cmd not in ("on", "off"):
                return self.send(400, json.dumps({"ok": False, "message": "cmd は on か off"}).encode(),
                                 "application/json")
            lt = light_mod()
            with AIRCON_LOCK:
                ok, msg = lt.run(cmd, by="app")
            body = {"ok": ok, "message": msg, "light": lt.payload()}
            self.send(200, json.dumps(body, ensure_ascii=False).encode(), "application/json")

        def stream(self, camera, plain=False):
            camera.join()
            try:
                self.send_response(200)
                self.send_header("Content-Type", "application/octet-stream" if plain
                                 else "multipart/x-mixed-replace; boundary=frame")
                self.send_header("Cache-Control", "no-store")
                self.end_headers()
                for f in camera.frames():
                    self.wfile.write(b"--frame\r\nContent-Type: image/jpeg\r\nContent-Length: "
                                     + str(len(f)).encode() + b"\r\n\r\n" + f + b"\r\n")
            except (BrokenPipeError, ConnectionResetError):
                pass
            finally:
                camera.leave()
    return H


def serve():
    cfg = config()
    ip = tailnet_ip()
    if not ip:
        sys.exit("tailnet の住所が見つかりません（Tailscale が切れている）")
    cameras = [make_camera(c, cfg) for c in cfg["cameras"]]
    srv = ThreadingHTTPServer((ip, cfg["port"]), make_handler(cfg, cameras))
    light_watch()
    srv.daemon_threads = True
    print(f"http://{ip}:{cfg['port']}/", flush=True)
    srv.serve_forever()


def install():
    PLIST.parent.mkdir(parents=True, exist_ok=True)
    # カメラの許可は専用アプリ（viewapp/make.sh で組む）にだけ付ける。アプリが無ければ温度だけの口として動く
    shell = APP / "Contents/MacOS/ReptilesView"
    me = str(pathlib.Path(__file__).resolve())
    args = [str(shell), sys.executable, me] if shell.exists() else [sys.executable, "-I", me]
    plistlib.dump({"Label": LABEL, "ProgramArguments": args,
                   "RunAtLoad": True, "KeepAlive": True, "ThrottleInterval": 30,
                   "EnvironmentVariables": {"PATH": "/opt/homebrew/bin:/usr/bin:/bin"},
                   "StandardOutPath": str(LOG), "StandardErrorPath": str(LOG)}, PLIST.open("wb"))
    uid = os.getuid()
    subprocess.run(["launchctl", "bootout", f"gui/{uid}/{LABEL}"], capture_output=True)
    subprocess.run(["launchctl", "bootstrap", f"gui/{uid}", str(PLIST)], check=True)
    print("常駐させた:", PLIST)


def uninstall():
    subprocess.run(["launchctl", "bootout", f"gui/{os.getuid()}/{LABEL}"], capture_output=True)
    PLIST.unlink(missing_ok=True)
    print("外した")


if __name__ == "__main__":
    {"install": install, "uninstall": uninstall}.get(sys.argv[1] if len(sys.argv) > 1 else "", serve)()
