#!/usr/bin/env python3
"""スタックチャンに聞くと、温度と湿度を答える。母艦で常駐させる。

  頭をポンと軽く触る →「なあに？」→ 話しかける（「温度は？」「湿度どう？」「様子は？」）
  → いまの値を読んで、気持ちのある声で答える。聞き取れなければ、もう一度ポンとして聞き直せる。
  長く撫でるのは、これまでどおり撫でられた反応だけ（console の受け持ち）。

  python voice_qa.py                    # 常駐
  python voice_qa.py --ask-now          # 触らずに1回だけ聞く（試し）
  python voice_qa.py --text 温度は？     # 聞き取りを飛ばして答える（試し）。--dry で声を出さない

聞き取りは、踊り（beat mode）が録り続けている音の直近を切り出して文字にする。
踊りを止めないので、console の状態に手を出さずに済む。踊りが止まっていれば gateway の listen を使う。
mcp と faster-whisper が要るので、stackchan-lab の .venv の python で動かす。
"""
import argparse, asyncio, csv, datetime as dt, json, os, pathlib, sys, time, tomllib

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from sensor_hub import DATA, FEEL, assess  # noqa: E402

EVENTS = pathlib.Path(os.environ.get("STACKCHAN_EVENTS", pathlib.Path.home() / ".claude" / "stackchan-events.jsonl"))
TAP_MAX_MS = 1500     # これより短いタッチを「ポン」とみなす。長いのは撫で
LISTEN_S = 5.0        # 「なあに？」のあと、話してもらう時間
COOLDOWN_S = 3.0      # 答え終わった直後のタッチは拾わない（答えの最中の撫でで二重に始めない）
FRESH_S = 15 * 60
QUIET_PEAK = 0.03     # これより小さい録音は無音とみなす
# 無音や雑音から whisper が作りがちな文（実測で「ご視聴ありがとうございました!」が出た）
HALLUCINATIONS = ("ご視聴ありがとうございました", "チャンネル登録", "お疲れ様でした", "最後までご視聴")     # ほかのケージの記録をどれだけ新しければ答えに使うか

TEMP = ("温度", "何度", "なんど", "暑", "あつ", "寒", "さむ")
HUMID = ("湿度", "しつど", "湿", "しめ", "じめ", "乾", "かわ", "カビ", "かび")
NAMES = {"とろび": ("とろび", "トロビ"), "かすれ": ("かすれ", "カスレ"), "おぼろ": ("おぼろ", "オボロ")}
SAY_HUMID = {"dry": "乾いてるよ。", "humid": "ちょっと湿ってるね。"}
SAY_TEMP = {"hot": "暑すぎるよ。", "cold": "寒いよ。"}


def load_cages(path=HERE / "cages.toml"):
    return tomllib.loads(pathlib.Path(path).read_text())["cage"]


def describe(c, t, h, want):
    """1つの場所の値を、聞かれた分だけ文にする。"""
    n = c.get("label", c["name"])
    if want == "temp":
        return f"{n}は{t:.1f}度。"
    if want == "humid":
        return f"{n}は湿度{h:.0f}パーセント。"
    return f"{n}は{t:.1f}度、湿度{h:.0f}パーセント。"


def answer(heard, readings, cages):
    """聞き取った文と、いまの値から、話す文を作る。文頭の絵文字が顔と声の気持ち。

    readings: {cage_id: (t, h)}。スタックチャンのまわり（id="stackchan"）は必ず入れる。
    """
    q = (heard or "").strip()
    if not q:
        return "🤔ん？聞こえなかった。もういっかい、頭をポンってして聞いてね。"
    by_id = {c["id"]: c for c in cages}
    temp, humid = any(k in q for k in TEMP), any(k in q for k in HUMID)
    want = "temp" if temp and not humid else "humid" if humid and not temp else "both"

    pre = ""
    for name, keys in NAMES.items():
        if any(k in q for k in keys):
            got = [cid for cid, c in by_id.items() if c.get("name") == name and cid in readings]
            if not got:
                pre += f"{name}のケージは、まだ測れていないの。"
    if not (temp or humid or pre or any(k in q for k in ("様子", "どう", "元気", "大丈夫", "部屋", "ここ"))):
        pre = "よく分からなかったけど、"

    parts, worst = [], None
    order = ["stackchan"] + sorted(k for k in readings if k != "stackchan")
    for cid in order:
        if cid not in readings or cid not in by_id:
            continue
        c, (t, h) = by_id[cid], readings[cid]
        k = assess(c, t, h)
        if want == "temp" and k in ("dry", "humid") or want == "humid" and k in ("hot", "cold"):
            k = None  # 聞かれていないほうの外れは、気持ちに混ぜない
        parts.append(describe(c, t, h, want) + (SAY_TEMP.get(k) or SAY_HUMID.get(k) or ""))
        worst = worst or k
    if not parts:
        return "😢ごめんね、温度計が読めないの。"
    tail = "ちょうどいいよ。" if worst is None else ""
    hint = by_id["stackchan"].get("humid_max_hint", "") if worst == "humid" and "stackchan" in by_id else ""
    return f"{FEEL[worst]}{pre}{''.join(parts)}{tail}{hint}"


def latest_records(cages, now=None):
    """ほかのケージの、新しい記録（見張りが書いた CSV）。"""
    now = now or time.time()
    out = {}
    p = DATA / f"{dt.date.today():%Y-%m-%d}.csv"
    if not p.exists():
        return out
    ids = {c["id"] for c in cages if c.get("enabled", True) and c["id"] != "stackchan"}
    for row in csv.DictReader(p.open()):
        if row["cage"] in ids:
            ts = dt.datetime.fromisoformat(row["time"]).timestamp()
            if now - ts <= FRESH_S:
                out[row["cage"]] = (float(row["temp_c"]), float(row["humid_pct"]))
    return out


class Ears:
    """聞き取り。faster-whisper の small を1回だけ読み込む。"""

    def __init__(self):
        self.model = None

    def load(self):
        from faster_whisper import WhisperModel
        self.model = WhisperModel("small", device="cpu", compute_type="int8")

    def text(self, wav_path):
        import numpy as np, wave
        with wave.open(wav_path) as w:
            a = np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(np.float32) / 32768
        peak = float(np.abs(a).max()) if a.size else 0.0
        if peak < QUIET_PEAK:  # 実測で無音の床は 0.005 前後。持ち上げると雑音から文が湧く
            return ""
        a = a * min(0.9 / peak, 10.0)  # 踊りの録音は小さいので揃える（上げすぎない）
        segs, _ = self.model.transcribe(a, language="ja", beam_size=5, vad_filter=True,
                                        initial_prompt="温度は？湿度は？とろび、かすれ、おぼろの様子は？")
        t = "".join(s.text for s in segs).strip()
        return "" if any(h in t for h in HALLUCINATIONS) else t


async def hear(link, ears):
    """「なあに？」のあとに話された言葉を返す。"""
    snap = await link.call("beat_meta_snapshot")
    if snap.get("active"):
        # 話した直後は録音が一瞬止まっている（実測 0.3 秒ほどで戻る）。戻るのを待ってから聞く
        for _ in range(12):
            if snap.get("capture_healthy"):
                break
            await asyncio.sleep(0.25)
            snap = await link.call("beat_meta_snapshot")
        await asyncio.sleep(LISTEN_S)
        r = await link.call("beat_clip_save", seconds=LISTEN_S)
        if not r.get("ok"):
            raise IOError(f"beat_clip_save: {r.get('error')}")
        try:
            return await asyncio.to_thread(ears.text, r["path"])
        finally:
            pathlib.Path(r["path"]).unlink(missing_ok=True)
    r = await link.call("listen", duration_ms=int(LISTEN_S * 1000), language="ja", motion="face-only")
    if r.get("error"):
        raise IOError(f"listen: {r['error']}")
    return (r.get("text") or "").strip()


async def one_turn(ears, cages, heard=None, dry=False):
    from stackchan_link import Link
    async with Link() as link:
        if heard is None:
            await link.say("🤔なあに？")
            heard = await hear(link, ears)
        readings = latest_records(cages)
        st = next((c for c in cages if c["id"] == "stackchan"), None)
        if st:
            try:
                readings["stackchan"] = await link.read_env(st.get("i2c_addr", 0x44))
            except Exception as e:
                print(f"[読めない] {e}", file=sys.stderr, flush=True)
        reply = answer(heard, readings, cages)
        print(f"{dt.datetime.now():%H:%M:%S} 聞いた「{heard}」→「{reply}」", flush=True)
        if not dry:
            await link.say(reply)
        return heard, reply


def taps(path=EVENTS):
    """touch イベントを末尾から追う。短いタッチ（ポン）の時刻を返し続ける。"""
    f, ino = None, None
    while True:
        try:
            st = path.stat()
            if f is None or st.st_ino != ino or st.st_size < f.tell():
                if f:
                    f.close()
                f = path.open()
                f.seek(0, 0 if ino is not None else 2)  # 最初だけ末尾から（起動前の分は無視）
                ino = st.st_ino
        except FileNotFoundError:
            time.sleep(1)
            continue
        line = f.readline()
        if not line:
            yield None
            continue
        try:
            ev = json.loads(line)
        except ValueError:
            continue
        short = ev.get("subtype") == "tap" or (ev.get("subtype") == "stroke" and
                                               int(ev.get("duration_ms") or 0) <= TAP_MAX_MS)
        if ev.get("event_type") == "touch" and short and time.time() - float(ev.get("ts_unix", 0)) < 5:
            yield ev


async def serve(ears, cages):
    print(f"聞き役: 頭をポンと触る（{TAP_MAX_MS}ms 以下）と聞きます。{EVENTS}", flush=True)
    quiet_until = 0.0
    for ev in taps():
        if ev is None:
            await asyncio.sleep(0.2)
            continue
        if time.time() < quiet_until:
            continue
        try:
            await one_turn(ears, cages)
        except Exception as e:  # 1回の失敗で聞き役を止めない
            print(f"[失敗] {type(e).__name__}: {e}", file=sys.stderr, flush=True)
        quiet_until = time.time() + COOLDOWN_S


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ask-now", action="store_true")
    ap.add_argument("--text")
    ap.add_argument("--dry", action="store_true")
    a = ap.parse_args()
    cages = load_cages()
    ears = Ears()
    if a.text is not None:
        return asyncio.run(one_turn(ears, cages, heard=a.text, dry=a.dry))
    ears.load()
    if a.ask_now:
        return asyncio.run(one_turn(ears, cages, dry=a.dry))
    asyncio.run(serve(ears, cages))


if __name__ == "__main__":
    main()
