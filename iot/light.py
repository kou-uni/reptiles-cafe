#!/usr/bin/env python3
"""部屋の照明を、夜に様子を見るあいだだけつける（2026-12-12 本人「夜に様子見たりするために」）。

  --on       つける（auto_off_minutes 分たったら、見る口が自動で消す）
  --off      消す
  --status

つけっぱなしにしない。爬虫類の夜を明るくしないため、つけたら必ず消す時刻を持つ。
赤外線は一方通行なので、ついたかどうかは分からない。書くのは「送った命令」だけ。
照明の ID は cages.toml [light] device_id_file（リポジトリの外）。switchbot.py --remotes で探す。
"""
import argparse, json, os, pathlib, sys, time, tomllib

HERE = pathlib.Path(__file__).resolve().parent
STATE = pathlib.Path(os.environ.get("REPTILES_STATE_DIR",
                                    pathlib.Path.home() / ".local/state/reptiles")) / "light.json"


def config():
    doc = tomllib.loads((HERE / "cages.toml").read_text(encoding="utf-8"))
    return {"device_id_file": "~/.config/reptiles/light-id", "auto_off_minutes": 10,
            "on_command": "turnOn", "off_command": "turnOff", **doc.get("light", {})}


def device(cfg):
    p = pathlib.Path(cfg["device_id_file"]).expanduser()
    try:
        return p.read_text().strip() or None
    except OSError:
        return None


def load_state(path=None):
    try:
        return json.loads((path or STATE).read_text())
    except (OSError, ValueError):
        return {}


def save_state(st, path=None):
    p = path or STATE
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(json.dumps(st, ensure_ascii=False))


def send(dev, cmd, cfg):
    sys.path.insert(0, str(HERE))
    import switchbot
    switchbot.command(dev, cfg["on_command"] if cmd == "on" else cfg["off_command"])


def run(cmd, now=None, by="hand", cfg=None, sender=send, path=None):
    """on / off を送る。返り値は (ok, 一言)"""
    cfg, now = cfg or config(), now or time.time()
    dev = device(cfg)
    if not dev:
        return False, "照明がまだ登録されていません（Mac で switchbot.py --remotes）"
    try:
        sender(dev, cmd, cfg)
    except Exception as e:
        return False, f"⚠️ 照明に命令を送れなかった（{type(e).__name__}）"
    st = {"mode": cmd, "since": now, "by": by}
    if cmd == "on":
        st["off_at"] = now + cfg["auto_off_minutes"] * 60
    save_state(st, path)
    if cmd == "on":
        return True, f"照明をつけました。{cfg['auto_off_minutes']}分で自動で消えます"
    return True, "照明を消しました"


def due(now=None, path=None):
    """自動で消す時刻を過ぎていれば True"""
    st = load_state(path)
    return st.get("mode") == "on" and (now or time.time()) >= st.get("off_at", 0)


def payload(now=None, cfg=None, path=None):
    cfg, now = cfg or config(), now or time.time()
    st = load_state(path)
    on = st.get("mode") == "on"
    return {"ready": device(cfg) is not None, "on": on, "since": st.get("since"), "by": st.get("by"),
            "off_at": st.get("off_at") if on else None, "auto_off_minutes": cfg["auto_off_minutes"]}


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    g = ap.add_mutually_exclusive_group(required=True)
    for k in ("on", "off", "status"):
        g.add_argument(f"--{k}", action="store_const", dest="cmd", const=k)
    a = ap.parse_args()
    print(json.dumps(payload(), ensure_ascii=False) if a.cmd == "status" else run(a.cmd)[1])
