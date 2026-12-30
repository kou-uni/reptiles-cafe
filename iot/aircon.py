#!/usr/bin/env python3
"""部屋のエアコン暖房を、温度でつけ・止める（#2）。

判断はこのスクリプトが持つ（決まった規則）。Hermes は「回す・知らせる・Slack で受け答えする」役。

  --tick     定期実行（Hermes の cron が10分ごと）。言うことがあるときだけ1行出す。空なら黙る
  --status   いまの温度と、最後に送った命令
  --heat     暖房をつける（上限を超えていたら断る）。--setpoint 20 で設定温度も変える（以後の自動にも使う）
  --off      止める

規則と値は cages.toml の [aircon]。温度は見張り（sensor_hub）が書いた CSV の最新値を使う。
最初は試運転（dry_run = true）：命令は送らず、送ったことにして記録だけする。
"""
import argparse, csv, datetime as dt, json, math, os, pathlib, sys, time, tomllib

HERE = pathlib.Path(__file__).resolve().parent
DATA = pathlib.Path(os.environ.get("REPTILES_ENV_DIR", pathlib.Path.home() / "reptiles-env"))
STATE = pathlib.Path(os.environ.get("REPTILES_STATE_DIR",
                                    pathlib.Path.home() / ".local/state/reptiles")) / "aircon.json"
# 送った命令の記録（1行1件、追記だけ）。誰が送ったか（auto＝母艦の自動／app＝アプリ／hand＝Slack・端末）
# 2026-12-12 本人「エアコンを入れた、切った、についても、見えるようにしたい」。リモコンで直接いじった分は残らない
EVENTS = STATE.parent / "aircon-events.jsonl"
HEAT_MODE = 5                # SwitchBot 赤外線エアコンの setAll のモード番号
# 風の強さ。cages.toml の [aircon] fan で選ぶ。「auto」はエアコン任せで、走り始めが強い
FANS = {"auto": 1, "low": 2, "medium": 3, "high": 4}
FAN_JA = {"auto": "自動", "low": "弱", "medium": "中", "high": "強"}


def ir_parameter(cmd, cfg):
    return f"{cfg['setpoint']},{HEAT_MODE},{FANS[cfg.get('fan', 'auto')]},{'on' if cmd == 'heat' else 'off'}"


def heat_label(cfg):
    return f"設定{cfg['setpoint']}℃・風{FAN_JA[cfg.get('fan', 'auto')]}"


def setpoint_range(cfg):
    """選べる設定温度。つける温度（on_below）〜止める温度（off_above）の間。
    これより低いと自動が冷えたまま送り直し続け、高いと自動の停止とぶつかる"""
    return math.ceil(cfg["on_below"]), math.floor(cfg["off_above"])


def effective(cfg, st):
    """設定温度は、本人が選んだもの（状態に残す）を cages.toml より先に使う（2026-12-12 本人「暖房の温度設定を指定できるように」）"""
    return dict(cfg, setpoint=st["setpoint"]) if st.get("setpoint") is not None else cfg


def _on(st, cmd, now, temp):
    st.update(mode=cmd, since=now, sent=now, temp_at=temp, warned=False)


def decide(temp, age_s, st, now, cfg):
    """(送る命令 or None, 新しい状態, 知らせる文 or None)。副作用なし。"""
    st = dict(st)
    if temp is None or age_s is None or age_s > cfg["stale_minutes"] * 60:
        if st.get("blind"):
            return None, st, None
        st["blind"] = True
        return None, st, (f"😢 部屋の温度が{cfg['stale_minutes']}分以上届いていない。"
                          "暖房を見張れていない。")
    said = []
    if st.pop("blind", False):
        said.append(f"温度がまた届くようになった（{temp:.1f}℃）。")
    mode = st.get("mode")

    if temp < cfg["on_below"] and mode != "heat":
        _on(st, "heat", now, temp)
        said.append(f"🔥 部屋が{temp:.1f}℃（{cfg['on_below']:g}℃未満）。"
                    f"暖房をつけた（{heat_label(cfg)}）。")
        return "heat", st, " ".join(said)

    # 止めるのは、こちらがつけた暖房だけ。夏の冷房を止めないため
    if temp > cfg["off_above"] and mode == "heat":
        _on(st, "off", now, temp)
        said.append(f"部屋が{temp:.1f}℃（{cfg['off_above']:g}℃超）。暖房を止めた。")
        return "off", st, " ".join(said)

    if mode == "heat" and temp < cfg["on_below"] + cfg["min_rise"]:
        waited = now - st["since"]
        if (not st.get("warned") and waited >= cfg["check_after_minutes"] * 60
                and temp - st["temp_at"] < cfg["min_rise"]):
            st.update(warned=True, sent=now)
            said.append(f"⚠️ 暖房をつけて{cfg['check_after_minutes']}分たっても上がっていない"
                        f"（{st['temp_at']:.1f}→{temp:.1f}℃）。赤外線が届いていないかもしれない。"
                        "もう一度送った。")
            return "heat", st, " ".join(said)
        # 冷えたままなら黙って送り直す。誰かがリモコンで消した場合もここで戻る
        if st.get("warned") and now - st["sent"] >= cfg["resend_minutes"] * 60:
            st["sent"] = now
            return "heat", st, " ".join(said) or None

    return None, st, " ".join(said) or None


def manual(cmd, temp, st, now, cfg):
    """Slack から頼まれたとき。つけるのは上限以下のときだけ。"""
    if cmd == "heat" and temp is not None and temp > cfg["off_above"]:
        return None, st, f"いま{temp:.1f}℃で{cfg['off_above']:g}℃を超えているので、暖房はつけない。"
    st = dict(st)
    _on(st, cmd, now, temp)
    if cmd == "heat":
        return cmd, st, f"🔥 暖房をつけた（{heat_label(cfg)}）。"
    return cmd, st, "暖房を止めた。"


# ---- ここから下は、ファイルと API に触る部分 ----

def config():
    c = tomllib.loads((HERE / "cages.toml").read_text())["aircon"]
    return c


def latest(cage, now=None):
    """見張りの CSV から、そのケージの最新値（温度, 何秒前）。無ければ (None, None)。"""
    now = now or time.time()
    today = dt.date.fromtimestamp(now)
    for day in (today, today - dt.timedelta(days=1)):
        p = DATA / f"{day:%Y-%m-%d}.csv"
        if not p.exists():
            continue
        last = None
        for row in csv.DictReader(p.open()):
            if row["cage"] == cage:
                last = row
        if last:
            ts = dt.datetime.fromisoformat(last["time"]).timestamp()
            return float(last["temp_c"]), now - ts
    return None, None


def load_state():
    try:
        return json.loads(STATE.read_text())
    except (FileNotFoundError, ValueError):
        return {}


def save_state(st):
    STATE.parent.mkdir(parents=True, exist_ok=True)
    STATE.write_text(json.dumps(st, ensure_ascii=False))


def send(cmd, cfg):
    """命令を送る。試運転なら送らない。失敗は例外。"""
    if cfg.get("dry_run", True):
        return
    import switchbot
    dev = pathlib.Path(cfg["device_id_file"]).expanduser().read_text().strip()
    switchbot.command(dev, "setAll", ir_parameter(cmd, cfg))


def record(cmd, by, cfg, temp, now, resend=False, path=None):
    path = path or EVENTS
    ev = {"t": int(now), "cmd": cmd, "by": by, "temp": temp,
          "setpoint": cfg["setpoint"] if cmd == "heat" else None}
    if cmd == "heat":
        ev["fan"] = cfg.get("fan", "auto")
    if resend:
        ev["resend"] = True
    if cfg.get("dry_run", True):
        ev["dry_run"] = True
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("a", encoding="utf-8") as f:
        f.write(json.dumps(ev, ensure_ascii=False) + "\n")


def events(since=0, path=None):
    """since（UNIX 秒）以降の記録。古い順"""
    try:
        lines = (path or EVENTS).read_text(encoding="utf-8").splitlines()
    except OSError:
        return []
    out = []
    for line in lines:
        try:
            ev = json.loads(line)
        except ValueError:
            continue
        if ev.get("t", 0) >= since:
            out.append(ev)
    return out


def run(kind, now=None, setpoint=None, by=None):
    cfg, now = config(), now or time.time()
    temp, age = latest(cfg["cage"], now)
    st = load_state()
    if setpoint is not None:
        lo, hi = setpoint_range(cfg)
        if kind != "heat" or not lo <= setpoint <= hi:
            return f"⚠️ 設定温度は、暖房をつけるときに{lo}〜{hi}℃の間で選んでください。"
        st = dict(st, setpoint=int(setpoint))
    cfg = effective(cfg, st)
    if kind == "tick":
        cmd, new, msg = decide(temp, age, st, now, cfg)
    else:
        cmd, new, msg = manual(kind, temp, st, now, cfg)
    if cmd:
        try:
            send(cmd, cfg)
            new.pop("send_failing", None)
            record(cmd, "auto" if kind == "tick" else (by or "hand"), cfg, temp, now,
                   resend=kind == "tick" and st.get("mode") == cmd)
        except Exception as e:  # 送れなければ状態を進めない。次の回にもう一度
            if st.get("send_failing") and kind == "tick":
                return None
            st["send_failing"] = True
            save_state(st)
            return f"⚠️ エアコンに命令を送れなかった（{type(e).__name__}: {e}）。"
    new["last_tick"] = now
    save_state(new)
    if msg and cfg.get("dry_run", True):
        msg = "（試運転・送っていない）" + msg
    return msg


def status(now=None):
    cfg, now = config(), now or time.time()
    temp, age = latest(cfg["cage"], now)
    st = load_state()
    cfg = effective(cfg, st)
    room = "部屋の温度は届いていない。" if temp is None else f"部屋は{temp:.1f}℃（{age / 60:.0f}分前）。"
    mode = {"heat": f"暖房 設定{cfg['setpoint']}℃", "off": "停止"}.get(st.get("mode"))
    last = "まだ命令は送っていない。" if not mode else \
        f"最後に送ったのは「{mode}」（{dt.datetime.fromtimestamp(st['since']):%m/%d %H:%M}）。"
    rule = (f"{cfg['on_below']:g}℃未満でつけ、{cfg['off_above']:g}℃超で止める。"
            + ("試運転中（実際には送っていない）。" if cfg.get("dry_run", True) else ""))
    return room + last + rule


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    g = ap.add_mutually_exclusive_group(required=True)
    for k in ("tick", "status", "heat", "off"):
        g.add_argument(f"--{k}", action="store_const", dest="kind", const=k)
    ap.add_argument("--setpoint", type=int, help="暖房の設定温度（--heat と一緒に）")
    a = ap.parse_args()
    if a.kind == "tick":  # 声で届かなかった知らせも、ここで一緒に Slack へ
        import outbox
        for line in outbox.drain():
            print(line)
    out = status() if a.kind == "status" else run(a.kind, setpoint=a.setpoint)
    if out:
        print(out)
