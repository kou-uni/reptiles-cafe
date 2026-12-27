"""部屋のエアコン暖房の判断（#2）。決めた規則をここで固定する。

20℃未満でつける（設定22℃）／26℃超で止める／30分で上がらなければ知らせて送り直す／
温度が届かなければ「見張れていない」と知らせる。
"""
import pathlib, sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "iot"))
import aircon  # noqa: E402

CFG = dict(on_below=20.0, setpoint=22, off_above=26.0, check_after_minutes=30,
           min_rise=0.5, resend_minutes=60, stale_minutes=15)
T0 = 1_000_000.0


def tick(temp, st, now=T0, age=60):
    return aircon.decide(temp, age, st, now, CFG)


def test_20度を切ったら暖房をつける():
    cmd, st, msg = tick(19.4, {})
    assert cmd == "heat" and st["mode"] == "heat"
    assert "19.4" in msg and "22" in msg


def test_ちょうどよい間は何もしない():
    for t in (20.0, 23.0, 26.0):
        cmd, st, msg = tick(t, {})
        assert (cmd, msg) == (None, None)


def test_つけた暖房は26度を超えたら止める():
    _, st, _ = tick(19.0, {})
    cmd, st, msg = tick(26.3, st, now=T0 + 3600)
    assert cmd == "off" and st["mode"] == "off" and "26.3" in msg


def test_こちらがつけていない空調は止めない():
    # 夏の冷房を、暑いからといって止めてはいけない
    for st in ({}, {"mode": "off"}):
        cmd, _, msg = tick(29.0, st)
        assert (cmd, msg) == (None, None)


def test_つけたまま下にいても毎回は送らない():
    _, st, _ = tick(19.0, {})
    cmd, st, msg = tick(19.2, st, now=T0 + 300)
    assert (cmd, msg) == (None, None)


def test_30分で上がらなければ知らせて送り直す():
    _, st, _ = tick(19.0, {})
    cmd, st, msg = tick(19.2, st, now=T0 + 30 * 60)
    assert cmd == "heat" and "届いていない" in msg
    # 知らせるのは1回だけ
    cmd, st, msg = tick(19.2, st, now=T0 + 35 * 60)
    assert (cmd, msg) == (None, None)


def test_上がっていれば知らせない():
    _, st, _ = tick(19.0, {})
    cmd, st, msg = tick(20.1, st, now=T0 + 30 * 60)
    assert (cmd, msg) == (None, None)


def test_冷えたままなら1時間ごとに黙って送り直す():
    # 赤外線は届いたか分からない。誰かがリモコンで消した場合もここで戻る
    _, st, _ = tick(19.0, {})
    _, st, _ = tick(19.1, st, now=T0 + 30 * 60)        # 知らせ＋送り直し
    cmd, st, msg = tick(19.1, st, now=T0 + 89 * 60)
    assert cmd is None
    cmd, st, msg = tick(19.1, st, now=T0 + 91 * 60)
    assert cmd == "heat" and msg is None


def test_温度が届かなければ見張れていないと1回だけ知らせる():
    cmd, st, msg = tick(None, {}, age=None)
    assert cmd is None and "見張れていない" in msg
    cmd, st, msg = tick(25.0, st, age=20 * 60)          # 古い値も届いていない扱い
    assert (cmd, msg) == (None, None)
    cmd, st, msg = tick(25.0, st, age=60)
    assert cmd is None and "また届く" in msg


def test_届かない間は空調を動かさない():
    _, st, _ = tick(19.0, {})
    cmd, _, _ = tick(30.0, st, now=T0 + 3600, age=20 * 60)
    assert cmd is None


def test_手でつけるとき26度を超えていたら断る():
    cmd, st, msg = aircon.manual("heat", 26.5, {}, T0, CFG)
    assert cmd is None and "つけない" in msg and st == {}
    cmd, st, msg = aircon.manual("heat", 21.0, {}, T0, CFG)
    assert cmd == "heat" and st["mode"] == "heat"


def test_手で止めるのはいつでもできる():
    cmd, st, msg = aircon.manual("off", 18.0, {"mode": "heat"}, T0, CFG)
    assert cmd == "off" and st["mode"] == "off"


def test_命令の中身():
    # SwitchBot の赤外線エアコン setAll：温度,モード(5=暖房),風量(1=自動),電源
    assert aircon.ir_parameter("heat", CFG) == "22,5,1,on"
    assert aircon.ir_parameter("off", CFG) == "22,5,1,off"


def test_風の強さを指定して弱くつける():
    # 風量 2＝弱。自動（1）は走り始めが強い
    low = dict(CFG, fan="low")
    assert aircon.ir_parameter("heat", low) == "22,5,2,on"
    _, _, msg = aircon.decide(19.0, 60, {}, T0, low)
    assert "風弱" in msg


def test_いまの設定ファイルは21度未満で弱くつける():
    cfg = aircon.config()
    assert cfg["on_below"] == 21.0 and cfg["fan"] == "low"


def test_選んだ設定温度が設定ファイルより先に使われる():
    assert aircon.effective(CFG, {})["setpoint"] == 22
    assert aircon.effective(CFG, {"setpoint": 20})["setpoint"] == 20
    assert aircon.ir_parameter("heat", aircon.effective(CFG, {"setpoint": 20})).startswith("20,")


def test_選べる設定温度はつける温度から止める温度まで():
    assert aircon.setpoint_range(CFG) == (20, 26)


def test_幅の外の設定温度は送らずに断る(monkeypatch, tmp_path):
    monkeypatch.setattr(aircon, "EVENTS", tmp_path / "events.jsonl")
    monkeypatch.setattr(aircon, "config", lambda: dict(CFG, cage="x"))
    monkeypatch.setattr(aircon, "latest", lambda cage, now: (19.0, 60))
    monkeypatch.setattr(aircon, "load_state", lambda: {})
    saved = []
    monkeypatch.setattr(aircon, "save_state", saved.append)
    assert "20〜26" in aircon.run("heat", now=1000, setpoint=30)
    assert "20〜26" in aircon.run("off", now=1000, setpoint=20)
    assert saved == []
    aircon.run("heat", now=1000, setpoint=21)
    assert saved[-1]["setpoint"] == 21 and saved[-1]["mode"] == "heat"


def test_送った命令は誰が送ったかと一緒に残る(monkeypatch, tmp_path):
    ev = tmp_path / "events.jsonl"
    monkeypatch.setattr(aircon, "EVENTS", ev)
    monkeypatch.setattr(aircon, "config", lambda: dict(CFG, cage="x"))
    monkeypatch.setattr(aircon, "latest", lambda cage, now: (19.0, 60))
    state = {}
    monkeypatch.setattr(aircon, "load_state", lambda: dict(state))
    monkeypatch.setattr(aircon, "save_state", lambda st: (state.clear(), state.update(st)))
    aircon.run("tick", now=1000)                     # 19℃ → 自動でつける
    aircon.run("off", now=2000, by="app")            # アプリで止める
    aircon.run("heat", now=3000, setpoint=22)        # Slack・端末から
    got = [(e["t"], e["cmd"], e["by"], e["setpoint"]) for e in aircon.events(path=ev)]
    assert got == [(1000, "heat", "auto", CFG["setpoint"]), (2000, "off", "app", None), (3000, "heat", "hand", 22)]
    assert [e["t"] for e in aircon.events(since=2000, path=ev)] == [2000, 3000]
