#!/usr/bin/env python3
"""ケージの温湿度を測り、記録し、外れたら知らせる。ラズパイで常駐させる。

  python3 sensor_hub.py --once      # 1回測って表示（配線の確認）
  python3 sensor_hub.py             # 常駐
  python3 sensor_hub.py --dry-run   # 知らせずに、知らせる文だけ表示

生データは ~/reptiles-env/YYYY-MM-DD.csv（git に入れない）。
"""
import argparse, csv, datetime as dt, os, sys, time, tomllib, pathlib

HERE = pathlib.Path(__file__).resolve().parent
DATA = pathlib.Path(os.environ.get("REPTILES_ENV_DIR", pathlib.Path.home() / "reptiles-env"))


def crc8(data: bytes) -> int:
    crc = 0xFF
    for b in data:
        crc ^= b
        for _ in range(8):
            crc = ((crc << 1) ^ 0x31) & 0xFF if crc & 0x80 else (crc << 1) & 0xFF
    return crc


def read_sht30(bus_no: int, addr: int):
    from smbus2 import SMBus, i2c_msg
    with SMBus(bus_no) as bus:
        bus.i2c_rdwr(i2c_msg.write(addr, [0x24, 0x00]))  # 単発測定・高精度・クロックストレッチなし
        time.sleep(0.02)
        rd = i2c_msg.read(addr, 6)
        bus.i2c_rdwr(rd)
        b = bytes(rd)
    if crc8(b[0:2]) != b[2] or crc8(b[3:5]) != b[5]:
        raise IOError("SHT30 CRC 不一致")
    t = -45 + 175 * ((b[0] << 8) | b[1]) / 65535
    h = 100 * ((b[3] << 8) | b[4]) / 65535
    return round(t, 2), round(h, 1)


def read_switchbot(c):
    import switchbot  # 同じフォルダ。鍵と機器 ID はリポジトリの外
    return switchbot.read_from_file(c["device_id_file"])


def read_stackchan(c):
    import stackchan_link  # スタックチャンの Grove Port A の ENV III を、gateway 越しに読む（母艦で動かす）
    return stackchan_link.read_env(c.get("i2c_addr", 0x44))


READERS = {
    "sht30": lambda c: read_sht30(c.get("i2c_bus", 1), c.get("i2c_addr", 0x44)),
    "switchbot": read_switchbot,
    "stackchan": read_stackchan,
}


def record(cage_id, t, h, now):
    DATA.mkdir(parents=True, exist_ok=True)
    p = DATA / f"{now:%Y-%m-%d}.csv"
    new = not p.exists()
    with p.open("a", newline="") as f:
        w = csv.writer(f)
        if new:
            w.writerow(["time", "cage", "temp_c", "humid_pct"])
        w.writerow([now.isoformat(timespec="seconds"), cage_id, t, h])


def assess(c, t, h):
    """外れ方を1語で返す（hot / cold / dry / humid）。収まっていれば None。"""
    if t > c["temp_max"]:
        return "hot"
    if t < c["temp_min"]:
        return "cold"
    if h < c["humid_min"]:
        return "dry"
    if h > c["humid_max"]:
        return "humid"
    return None


# 文頭の絵文字が、スタックチャンの顔と声の気持ちになる（Ono_Anna のとき。VOICEVOX では顔だけ）
FEEL = {None: "😊", "hot": "😲", "cold": "😢", "dry": "😢", "humid": "🤔"}


def judge(c, t, h):
    """外れていれば理由の文を返す。"""
    n = c.get("label", f"{c['name']}の部屋")
    k = assess(c, t, h)
    if k == "hot":
        return f"{FEEL[k]}{n}が暑いよ。{t:.1f}度。"
    if k == "cold":
        return f"{FEEL[k]}{n}が寒いよ。{t:.1f}度。"
    if k == "dry":
        return f"{FEEL[k]}{n}が乾いてるよ。湿度{h:.0f}パーセント。"
    if k == "humid":
        return f"{FEEL[k]}{n}が湿りすぎだよ。湿度{h:.0f}パーセント。" + c.get("humid_max_hint", "")
    return None


NOTIFY = "console"  # [defaults] notify で上書き。gateway = 母艦で直接話す / console = ラズパイから console 経由


def notify(text, dry):
    print(f"[知らせ] {text}", flush=True)
    if dry:
        return
    try:
        if NOTIFY == "gateway":
            import stackchan_link  # 声が落ちていたら VOICEVOX で言い直す
            stackchan_link.say(text)
        else:
            import notify as n  # 同じフォルダの notify.py（console の /api/speak）
            n.say(text)
    except Exception as e:  # 知らせが失敗しても見張りは止めない
        print(f"[知らせ失敗] {e}", file=sys.stderr, flush=True)
        try:  # 声がだめなら Slack へ回す（aircon.py --tick が10分ごとに拾う）
            import outbox
            outbox.put(text)
        except Exception as e2:
            print(f"[置き場にも書けない] {e2}", file=sys.stderr, flush=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--once", action="store_true")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--config", default=str(HERE / "cages.toml"))
    a = ap.parse_args()
    cfg = tomllib.loads(pathlib.Path(a.config).read_text())
    d = cfg["defaults"]
    global NOTIFY
    NOTIFY = d.get("notify", NOTIFY)
    cages = [c for c in cfg["cage"] if c.get("enabled", True)]
    for c in cages:  # ケージごとに上書きできる
        for k in ("breach_minutes", "repeat_minutes", "silence_minutes"):
            c.setdefault(k, d[k])
    sys.path.insert(0, str(HERE))

    state = {c["id"]: {"breach_since": None, "last_ok": time.time(), "last_alert": 0.0} for c in cages}
    while True:
        now = dt.datetime.now().astimezone()
        for c in cages:
            s = state[c["id"]]
            try:
                t, h = READERS[c["sensor"]](c)
            except Exception as e:
                print(f"{now:%H:%M:%S} {c['id']}: 読めない ({e})", flush=True)
                if a.once:
                    continue
                if time.time() - s["last_ok"] > c["silence_minutes"] * 60 and \
                        time.time() - s["last_alert"] > c["repeat_minutes"] * 60:
                    notify(f"😢{c['name']}の温度計が読めないよ。見張れていません。", a.dry_run)
                    s["last_alert"] = time.time()
                continue
            s["last_ok"] = time.time()
            record(c["id"], t, h, now)
            msg = judge(c, t, h)
            print(f"{now:%H:%M:%S} {c['id']}: {t:.1f}°C {h:.0f}%" + (f"  ← {msg}" if msg else ""), flush=True)
            if a.once:
                continue
            if msg:
                s["breach_since"] = s["breach_since"] or time.time()
                if time.time() - s["breach_since"] >= c["breach_minutes"] * 60 and \
                        time.time() - s["last_alert"] > c["repeat_minutes"] * 60:
                    notify(msg, a.dry_run)
                    s["last_alert"] = time.time()
            else:
                s["breach_since"] = None
        if a.once:
            return
        time.sleep(d["interval_sec"])


if __name__ == "__main__":
    main()
