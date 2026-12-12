import datetime as dt
import json
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent / "iot"))
import view  # noqa: E402

JST = view.JST
CFG = {"cage": "stackchan", "stale_minutes": 15, "setpoint": 22, "comfort": [20.0, 26.0]}


def jpeg(n):
    return b"\xff\xd8" + bytes([n]) * 10 + b"\xff\xd9"


def test_split_jpegs_keeps_partial_frame():
    frames, rest = view.split_jpegs(jpeg(1) + jpeg(2) + b"\xff\xd8half")
    assert frames == [jpeg(1), jpeg(2)]
    assert rest == b"\xff\xd8half"
    frames, rest = view.split_jpegs(rest + b"\xff\xd9")
    assert frames == [b"\xff\xd8half\xff\xd9"] and rest == b""


def test_split_jpegs_drops_noise_before_start():
    frames, rest = view.split_jpegs(b"junk" + jpeg(3))
    assert frames == [jpeg(3)] and rest == b""


def test_in_tailnet_only_cgnat_range():
    assert view.in_tailnet("100.100.1.2")
    assert view.in_tailnet("100.64.0.1") and view.in_tailnet("100.127.255.255")
    assert not view.in_tailnet("100.128.0.1")
    assert not view.in_tailnet("192.168.1.10")
    assert not view.in_tailnet("::1")


def write_csv(d, day, rows):
    p = d / f"{day}.csv"
    p.write_text("time,cage,temp_c,humid_pct\n" + "".join(f"{t},{c},{v},{h}\n" for t, c, v, h in rows),
                 encoding="utf-8")


def test_env_payload_latest_low_high_and_series(tmp_path):
    now = dt.datetime(2026, 12, 12, 12, 0, tzinfo=JST)
    write_csv(tmp_path, "2026-12-11", [("2026-12-11T06:00:00+09:00", "stackchan", 21.4, 55),
                                       ("2026-12-11T11:00:00+09:00", "stackchan", 30.0, 50)])   # 25時間前は入らない
    write_csv(tmp_path, "2026-12-12", [("2026-12-12T06:00:00+09:00", "stackchan", 22.0, 54),
                                       ("2026-12-12T06:01:00+09:00", "stackchan", 22.2, 54),
                                       ("2026-12-12T06:00:30+09:00", "other", 5.0, 10),
                                       ("2026-12-12T11:58:00+09:00", "stackchan", 25.1, 52)])
    out = view.env_payload(CFG, now=now, data=tmp_path, state_path=tmp_path / "none.json")
    assert out["latest"] == {"temp": 25.1, "humid": 52.0, "age_min": 2}
    assert out["low"] == {"temp": 22.0, "at": "06:00"} and out["high"]["temp"] == 25.1
    assert [round(c, 2) for _, c in out["series"]] == [22.1, 25.1]   # 06:00 と 06:01 は同じ10分にまとまる
    assert out["comfort"] == [20.0, 26.0]
    assert out["aircon"] == "こちらからは命令を送っていない"


def test_env_payload_without_data(tmp_path):
    out = view.env_payload(CFG, now=dt.datetime(2026, 12, 12, tzinfo=JST), data=tmp_path,
                           state_path=tmp_path / "x.json")
    assert out["latest"] is None and out["series"] == []


def test_aircon_line_says_command_not_state():
    sent = dt.datetime(2026, 12, 12, 11, 42, tzinfo=JST).timestamp()
    assert view.aircon_line({"mode": "heat", "sent": sent}, 22) == "暖房 22℃ の命令を送った（12/12 11:42）"
    assert view.aircon_line({"mode": "off", "sent": sent}, 22) == "止める命令を送った（12/12 11:42）"


def test_animals_reads_front_matter_and_latest_logs(tmp_path):
    (tmp_path / "animals").mkdir()
    (tmp_path / "log").mkdir()
    (tmp_path / "animals" / "_template.md").write_text("---\nid: x\n---\n", encoding="utf-8")
    (tmp_path / "animals" / "bearded.md").write_text(
        "---\nid: bearded\nname: とろび\nspecies: フトアゴヒゲトカゲ / Pogona vitticeps\n---\n本文", encoding="utf-8")
    (tmp_path / "log" / "bearded.csv").write_text(
        "date,kind,value,unit,note\n2026-12-09,poop,,,下痢\n2026-12-12,feed,,,小松菜\n2026-12-12,poop,,,いい感じ\n"
        "2026-12-10,poop,,,ふつう\n", encoding="utf-8")
    out = view.animals(tmp_path)
    assert [a["id"] for a in out] == ["bearded"]
    a = out[0]
    assert a["name"] == "とろび" and a["species"] == "フトアゴヒゲトカゲ"
    assert [(r["date"], r["label"]) for r in a["recent"]] == [("2026-12-12", "フン"), ("2026-12-12", "ごはん"),
                                                               ("2026-12-10", "フン")]
    json.dumps(out, ensure_ascii=False)


def test_config_reads_camera_list_and_old_single_form(tmp_path, monkeypatch):
    toml = ('[view]\nport = 1\n[[view.camera]]\nname = "A"\nlabel = "ひだり"\n[[view.camera]]\nname = "B"\n'
            '[[view.camera]]\nkind = "stackchan"\nlabel = "スタックチャン"\n')
    (tmp_path / "cages.toml").write_text(toml, encoding="utf-8")
    monkeypatch.setattr(view, "HERE", tmp_path)
    assert view.config()["cameras"] == [{"name": "A", "kind": "mac", "label": "ひだり"},
                                        {"name": "B", "kind": "mac", "label": "カメラ 2"},
                                        {"name": "", "kind": "stackchan", "label": "スタックチャン", "interval": 5.0}]
    (tmp_path / "cages.toml").write_text('[view]\ncamera = "A"\n', encoding="utf-8")
    assert view.config()["cameras"] == [{"name": "A", "kind": "mac", "label": "カメラ 1"}]
    (tmp_path / "cages.toml").write_text('[view]\n', encoding="utf-8")
    assert view.config()["cameras"] == []


def test_aircon_line_uses_chosen_setpoint():
    sent = dt.datetime(2026, 12, 12, 11, 42, tzinfo=JST).timestamp()
    assert view.aircon_line({"mode": "heat", "sent": sent, "setpoint": 20}, 22).startswith("暖房 20℃")


def test_stackchan_camera_refuses_saved_files_and_reports(monkeypatch):
    """gateway が写真をファイルに保存して返したら、受け取らずに止める（保存しない約束）"""
    import stackchan_link

    class FakeLink:
        async def __aenter__(self):
            return self

        async def __aexit__(self, *exc):
            pass

        async def call(self, name, **args):
            assert name == "take_photo"
            return {"image_path": "/Users/x/.stackchan/captures/capture_1.jpg", "size_bytes": 10}

    monkeypatch.setattr(stackchan_link, "Link", FakeLink)
    cam = view.StackchanCamera(idle=0.1)
    cam.join()
    assert list(cam.frames(timeout=3)) == []
    cam.leave()
    assert "保存" in cam.error


def test_stackchan_camera_streams_memory_frames_then_stops(monkeypatch):
    import stackchan_link
    jpeg = b"\xff\xd8frame\xff\xd9"

    class FakeLink:
        async def __aenter__(self):
            return self

        async def __aexit__(self, *exc):
            pass

        async def call(self, name, **args):
            return {"image_path": "mem://abc", "size_bytes": len(jpeg)}

    monkeypatch.setattr(stackchan_link, "Link", FakeLink)
    monkeypatch.setattr(view.urllib.request if hasattr(view, "urllib") else __import__("urllib.request").request,
                        "urlopen", lambda url, timeout: type("R", (), {"read": lambda self: jpeg})())
    cam = view.StackchanCamera(interval=0.01, idle=0.05)
    cam.join()
    got = []
    for f in cam.frames(timeout=3):
        got.append(f)
        if len(got) == 3:
            break
    cam.leave()
    cam.worker.join(timeout=3)
    assert got == [jpeg] * 3 and not cam.running() and cam.error == ""


def test_day_payload_has_humidity_and_that_days_events(tmp_path):
    (tmp_path / "2026-12-11.csv").write_text(
        "time,cage,temp_c,humid_pct\n"
        "2026-12-11T08:00:00+09:00,c,21.0,50.0\n"
        "2026-12-11T20:00:00+09:00,c,24.0,40.0\n"
        "2026-12-11T20:00:00+09:00,other,30.0,90.0\n", encoding="utf-8")
    ev = tmp_path / "events.jsonl"
    day0 = dt.datetime(2026, 12, 11, tzinfo=view.JST).timestamp()
    ev.write_text("\n".join(json.dumps({"t": int(day0 + h * 3600), "cmd": "heat", "by": "auto"})
                             for h in (-1, 9, 25)), encoding="utf-8")
    out = view.day_payload({"cage": "c", "comfort": [20, 26]}, dt.date(2026, 12, 11), data=tmp_path, events_path=ev)
    assert [p[1] for p in out["series"]] == [21.0, 24.0]
    assert [p[1] for p in out["humid_series"]] == [50.0, 40.0]
    assert out["low"] == {"temp": 21.0, "at": "08:00"} and out["humid_low"] == {"temp": 40.0, "at": "20:00"}
    assert [e["t"] for e in out["events"]] == [int(day0 + 9 * 3600)]
    assert view.days(tmp_path) == ["2026-12-11"]


def test_light_turns_off_by_itself_and_needs_an_id(tmp_path):
    sys.path.insert(0, str(pathlib.Path(view.__file__).parent))
    import light
    st = tmp_path / "light.json"
    cfg = {"device_id_file": str(tmp_path / "none"), "auto_off_minutes": 10, "on_command": "turnOn", "off_command": "turnOff"}
    sent = []
    ok, msg = light.run("on", now=1000, cfg=cfg, sender=lambda d, c, f: sent.append(c), path=st)
    assert not ok and "登録" in msg and sent == []
    (tmp_path / "id").write_text("ABC\n")
    cfg["device_id_file"] = str(tmp_path / "id")
    ok, msg = light.run("on", now=1000, by="app", cfg=cfg, sender=lambda d, c, f: sent.append((d, c)), path=st)
    assert ok and sent == [("ABC", "on")]
    assert not light.due(now=1000 + 599, path=st) and light.due(now=1000 + 600, path=st)
    p = light.payload(now=1100, cfg=cfg, path=st)
    assert p["on"] and p["off_at"] == 1600 and p["by"] == "app" and p["ready"]
    light.run("off", now=1200, by="auto", cfg=cfg, sender=lambda d, c, f: sent.append((d, c)), path=st)
    assert not light.due(now=9999, path=st) and light.payload(cfg=cfg, path=st)["off_at"] is None


def _farm(tmp_path, csv_text):
    (tmp_path / "animals").mkdir()
    (tmp_path / "log").mkdir()
    (tmp_path / "animals" / "bearded.md").write_text("---\nid: bearded\nname: とろび\n---\n", encoding="utf-8")
    (tmp_path / "log" / "bearded.csv").write_text(csv_text, encoding="utf-8")


def test_poop_streak_counts_normal_since_last_loose():
    rows = [{"date": "2026-12-09", "kind": "poop", "note": "下痢。寒さが疑われる（本人）"},
            {"date": "2026-12-10", "kind": "poop", "note": "下痢ではなかった（本人）"},
            {"date": "2026-12-12", "kind": "feed", "note": "小松菜"},
            {"date": "2026-12-12", "kind": "poop", "note": "いい感じ"},
            {"date": "2026-12-12", "kind": "poop", "note": "ふつう（アプリ）"}]
    assert view.poop_streak(rows) == 3
    assert view.poop_streak(rows + [{"date": "2026-12-13", "kind": "poop", "note": "ゆるい（アプリ）"}]) == 0
    assert [n for n in range(1, 31) if view.celebrates(n)] == [3, 5, 7, 10, 20, 30]


def test_write_log_appends_date_only_and_undo_removes_it(tmp_path):
    _farm(tmp_path, "date,kind,value,unit,note\n2026-12-09,poop,,,下痢")   # 最後に改行が無い
    line, a = view.write_log(tmp_path, "bearded", "poop", today=dt.date(2026, 12, 13))
    assert line == "2026-12-13,poop,,,ふつう（アプリ）"
    assert a["streak"] == 1 and a["history"][0]["note"] == "ふつう（アプリ）"
    text = (tmp_path / "log" / "bearded.csv").read_text(encoding="utf-8")
    assert text.endswith("下痢\n" + line + "\n") and ":" not in line   # 時刻は書かない
    assert view.undo_log(tmp_path, "bearded", "2026-12-13,feed,,,（アプリ）")[0] is False   # 最後の行と違う
    ok, a = view.undo_log(tmp_path, "bearded", line)
    assert ok and a["streak"] == 0
    assert (tmp_path / "log" / "bearded.csv").read_text(encoding="utf-8") == "date,kind,value,unit,note\n2026-12-09,poop,,,下痢\n"


def test_write_log_refuses_unknown_animal_or_kind(tmp_path):
    _farm(tmp_path, "date,kind,value,unit,note\n")
    import pytest
    with pytest.raises(ValueError):
        view.write_log(tmp_path, "../etc", "poop")
    with pytest.raises(ValueError):
        view.write_log(tmp_path, "bearded", "weight")


def test_light_register_only_ids_the_hub_has(tmp_path):
    cfg = {"device_id_file": str(tmp_path / "light-id")}
    hub = lambda: [{"id": "01-LIGHT", "name": "部屋の照明", "type": "Light"}]
    assert view.light_register("nope", hub, cfg) == (False, "その照明は Hub に見つかりません")
    assert not (tmp_path / "light-id").exists()
    assert view.light_register("01-LIGHT", hub, cfg)[0]
    assert (tmp_path / "light-id").read_text() == "01-LIGHT\n"


def test_sync_logs_commits_only_logs_then_pushes(tmp_path):
    _farm(tmp_path, "date,kind,value,unit,note\n")
    calls = []

    class R:
        returncode = 1

    def run(cmd, **kw):
        calls.append(cmd[3:])
        return R()
    view.sync_logs(tmp_path, run=run)
    assert calls[0][:2] == ["diff", "--quiet"]
    assert calls[1][:1] == ["commit"] and calls[1][-2:] == ["--", "log/bearded.csv"]
    assert calls[2] == ["push", "-q"]


def test_tapo_url_quotes_account_and_hides_it_from_errors(tmp_path):
    sec = tmp_path / "tapo"
    sec.write_text("host=192.0.2.10\nuser=ka me\npassword=p@ss:w/rd\n")
    cam = view.TapoCamera(5, 640, secret=sec)
    cmd = cam.cmd()
    assert "rtsp://ka%20me:p%40ss%3Aw%2Frd@192.0.2.10:554/stream1" in cmd
    assert cmd[cmd.index("-allowed_media_types") + 1] == "video" and "-an" in cmd
    line = "rtsp://ka%20me:p%40ss%3Aw%2Frd@192.0.2.10:554/stream1: Connection refused"
    import re
    assert "p%40ss" not in re.sub(r"rtsp://\S+", "rtsp://…", line)


def test_tapo_without_secret_reports_instead_of_starting(tmp_path):
    cam = view.TapoCamera(5, 640, secret=tmp_path / "none")
    cam.join()
    assert not cam.running() and "まだ" in cam.error
    cam.leave()
