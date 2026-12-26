import datetime as dt
import json
import re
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


def test_switch_to_switchbot_keeps_older_sensor_only_before_it(tmp_path):
    """2026-12-26 スタックチャンの ENV III から SwitchBot へ。前の線は、SwitchBot が届き始める前の分だけ残す"""
    now = dt.datetime(2026, 12, 26, 18, 0, tzinfo=JST)
    write_csv(tmp_path, "2026-12-26", [("2026-12-26T09:00:00+09:00", "stackchan", 21.0, 40),
                                       ("2026-12-26T17:00:00+09:00", "room", 26.1, 30),
                                       ("2026-12-26T17:30:00+09:00", "stackchan", 99.0, 99),   # 替えたあとに来た前の値は使わない
                                       ("2026-12-26T17:58:00+09:00", "room", 26.3, 31)])
    cfg = dict(CFG, cage="room", history=["stackchan"], source="SwitchBot ハブ2")
    out = view.env_payload(cfg, now=now, data=tmp_path, state_path=tmp_path / "none.json")
    assert out["latest"] == {"temp": 26.3, "humid": 31.0, "age_min": 2}
    assert out["source"] == "SwitchBot ハブ2"
    assert [c for _, c in out["series"]] == [21.0, 26.1, 26.3]
    day = view.day_payload(cfg, dt.date(2026, 12, 26), data=tmp_path, events_path=tmp_path / "none.jsonl")
    assert [c for _, c in day["series"]] == [21.0, 26.1, 26.3]


def test_config_reads_switchbot_as_the_source():
    cfg = view.config()
    assert cfg["cage"] == "room" and cfg["source"].startswith("SwitchBot")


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


def jpeg_size(b):
    """JPEG の幅と高さ（SOF を読む）"""
    i = 2
    while i + 9 < len(b):
        if b[i] != 0xFF:
            i += 1
            continue
        if b[i + 1] in (0xC0, 0xC1, 0xC2):
            return int.from_bytes(b[i + 7:i + 9], "big"), int.from_bytes(b[i + 5:i + 7], "big")
        i += 2 + int.from_bytes(b[i + 2:i + 4], "big")


def test_crop_box_snaps_outward_and_refuses_garbage():
    assert view.crop_box("0.25,0.25,0.5,0.5") == (32, 32, 64, 64)
    assert view.crop_box("0.001,0,0.4,0.4") == (0, 0, 52, 52)      # 見えている所は必ず入る（外へ広げる）
    assert view.crop_box("0.9,0.9,0.5,0.5") == (115, 115, 13, 13)  # はみ出しは切る
    assert view.crop_box("0.5,0.5,0.001,0.001") == (60, 60, 8, 8)  # 小さすぎる所は 1/16 まで広げる
    for bad in ("", "1,2,3", "a,b,c,d", "nan,0,1,1", "0,0,0,1", "0,0,inf,1"):
        assert view.crop_box(bad) is None


def test_plain_cameras_refuse_crops():
    cam = view.Camera("x", 5, 960)
    assert cam.view() is cam and cam.view((0, 0, 8, 8)) is None
    st = view.StackchanCamera()
    assert st.view() is st and st.view((0, 0, 8, 8)) is None and not st.sharp
    # 見る口はどのカメラにも live= を渡す。受け取れないとスタックチャンの映像が 500 で落ちていた（12/20）
    assert cam.view(live=False) is cam and st.view(live=False) is st and st.view(None, live=True) is st


def test_sharp_camera_limits_crops_but_never_the_plain_view(monkeypatch):
    class Running:
        def poll(self):
            return None
    monkeypatch.setattr(view.Camera, "_start", lambda self: Running())
    monkeypatch.setattr(view.Cut, "_start", lambda self: Running())
    cam = view.Camera("x", 5, 960)
    cam.sharp = True
    for i in range(view.Camera.CROPS):
        cam.view((i * 8, 0, 8, 8)).join()
    assert cam.view((100, 0, 8, 8)) is None
    assert cam.view((0, 0, 8, 8)) is not None   # 同じ所は同じ口
    assert isinstance(cam.view(), view.Cut)
    assert cam.viewers == view.Camera.CROPS     # Cut に入った分だけ、カメラにも入っている


def test_sharp_camera_cuts_from_one_source_and_stops():
    import shutil, time
    starts = []

    class Fake(view.Camera):   # 2304×1296 の試験の絵（実物のカメラは使わない）
        sharp = True

        def cmd(self):
            starts.append(1)
            return [shutil.which("ffmpeg"), "-hide_banner", "-loglevel", "error", "-re", "-f", "lavfi",
                    "-i", "testsrc2=size=2304x1296:rate=5", "-f", "image2pipe", "-vcodec", "mjpeg", "-q:v", "3", "-"]

    cam = Fake("fake", 5, 960, idle=0.5)
    base, near = cam.view(), cam.view(view.crop_box("0.3,0.3,0.4,0.4"))
    assert base is cam.view() and base is not near
    sizes = {}
    base.join()
    near.join()
    try:
        t0 = time.monotonic()
        for name, v in (("base", base), ("near", near)):
            sizes[name] = jpeg_size(next(v.frames()))
        first = time.monotonic() - t0
        assert len(starts) == 1 and cam.viewers == 2   # カメラとのつなぎは1本
    finally:
        base.leave()
        near.leave()
    assert sizes["base"] == (960, 540)
    assert sizes["near"] == (936, 526)   # 0.3〜0.7 を 1/128 の目で外へ → 52/128 ＝ 元の 936×526 をそのまま
    assert first < 3, first
    time.sleep(1.5)
    assert not cam.running() and not base.running() and not near.running()
    assert cam.problem() == ""   # 止めたときの終わり方はエラーにしない


def test_config_passes_rotate_and_fps_for_tapo(tmp_path, monkeypatch):
    toml = '[view]\nfps = 5\n[[view.camera]]\nkind = "tapo"\nlabel = "Tapo"\nrotate = 180\nfps = 15\n'
    (tmp_path / "cages.toml").write_text(toml, encoding="utf-8")
    monkeypatch.setattr(view, "HERE", tmp_path)
    cfg = view.config()
    assert cfg["cameras"] == [{"name": "", "kind": "tapo", "label": "Tapo", "rotate": 180, "fps": 15}]
    cam = view.make_camera(cfg["cameras"][0], dict(cfg, width=960))
    assert (cam.fps, cam.view_fps, cam.turn) == (15, 5, "hflip,vflip")   # カメラからは 15、アプリには 5


def test_tapo_turns_upside_down_camera_at_the_source(tmp_path):
    sec = tmp_path / "tapo"
    sec.write_text("host=192.0.2.10\nuser=u\npassword=p\n")
    cmd = view.TapoCamera(15, 960, secret=sec, rotate=180).cmd()
    assert cmd[cmd.index("-vf") + 1] == "fps=15,hflip,vflip"   # 逆さ付けは 180° 回す（上下だけだと左右が鏡になる）
    cmd = view.TapoCamera(5, 960, secret=sec).cmd()
    assert cmd[cmd.index("-vf") + 1] == "fps=5"
    import pytest
    with pytest.raises(ValueError):
        view.TapoCamera(5, 960, secret=sec, rotate=45)


def test_live_page_points_at_tapo_even_when_cameras_move():
    cams = [{"kind": "mac"}, {"kind": "tapo"}, {"kind": "stackchan"}]
    assert view.live_camera({"cameras": cams}) == 1
    assert view.live_camera({"cameras": cams}, "2") == 2
    assert view.live_camera({"cameras": cams}, "3") is None
    assert view.live_camera({"cameras": [{"kind": "mac"}]}) == 0
    assert view.live_camera({"cameras": []}) is None
    page = view.LIVE_PAGE.read_text(encoding="utf-8")
    assert '"__CAM__"' in page and "look=live" in page


def test_live_page_carries_the_scene_only_for_cameras_that_have_one():
    cfg = {"cameras": [{"kind": "tapo", "scene": {"horizon": 58, "lid": [[0, 0, 100, 0, 100, 20]]}},
                       {"kind": "stackchan"}]}
    page = view.live_page(cfg, 0)
    assert "__SCENE__" not in page and "__CAM__" not in page
    assert 'const SCENE = {"horizon": 58' in page and 'const CAM = "0"' in page
    assert "const SCENE = null;" in view.live_page(cfg, 1)   # scene の無いカメラは、元の映像のまま
    bad = {"cameras": [{"kind": "tapo", "scene": {"label": "</script><script>alert(1)"}}]}
    assert "</script><script>" not in view.live_page(bad, 0)   # 設定の文字でページを壊さない


def test_live_scene_is_reread_from_cages_toml(monkeypatch):
    # 形を直したら、常駐を入れ直さずに次の /live から効く（起動時の形のまま出していた、2026-12-26）
    cfg = {"cameras": [{"name": "tapo", "kind": "tapo", "scene": {"horizon": 58}}, {"name": "mac", "kind": "mac"}]}
    monkeypatch.setattr(view, "config", lambda: {"cameras": [{"name": "tapo", "kind": "tapo", "scene": {"horizon": 60}}]})
    cams = view.live_scene(cfg)["cameras"]
    assert cams[0]["scene"] == {"horizon": 60} and cams[1] == {"name": "mac", "kind": "mac"}   # 並びは起動時のまま
    def broken():
        raise ValueError("書きかけ")
    monkeypatch.setattr(view, "config", broken)
    assert view.live_scene(cfg) is cfg   # 読めなければ起動時の形で出す
    # 名前の無いカメラが 2 台（Tapo とスタックチャン）でも、背景の無いほうで上書きしない（12/26 実際に起きた）
    cfg = {"cameras": [{"name": "", "kind": "tapo", "label": "Tapo", "scene": {"horizon": 58}},
                       {"name": "", "kind": "stackchan", "label": "スタックチャン"}]}
    monkeypatch.setattr(view, "config", lambda: {"cameras": [{"name": "", "kind": "tapo", "label": "Tapo", "scene": {"horizon": 60}},
                                                             {"name": "", "kind": "stackchan", "label": "スタックチャン"}]})
    cams = view.live_scene(cfg)["cameras"]
    assert cams[0]["scene"] == {"horizon": 60} and cams[1].get("scene") is None


def test_live_page_carries_the_scene_of_the_real_config():
    """本物の cages.toml で、背景を持つカメラの /live に scene が入る（null で出て、仮想化が丸ごと消えていた、12/26）"""
    cfg = view.config()
    n = next(i for i, c in enumerate(cfg["cameras"]) if "scene" in c)
    page = view.live_page(view.live_scene(cfg), n)
    assert "const SCENE = null" not in page and '"horizon"' in page


def test_cages_toml_scene_is_well_formed():
    """カメラを動かして測り直したとき、形の書き損じ（点の数が奇数・% の外）で /live を壊さない"""
    scene = next(c["scene"] for c in view.config()["cameras"] if "scene" in c)
    assert 0 < scene["horizon"] < 100
    assert len(scene["lamp"]) == 4
    for key in ("lid", "walls", "floor", "shade", "decor", "floor_hint"):
        for pts in scene.get(key, []):
            assert len(pts) % 2 == 0 and len(pts) >= 6, key
            assert all(0 <= x <= 100 for x in pts), key
    if "board" in scene:   # 形を測った時の板の縁（x 左, x 右, y 上）：カメラのずれはこれと比べて出す
        l, r, t = scene["board"]
        assert 0 < l < r < 100 and 0 < t < 50
    for key in ("osd", "view"):   # 時刻の四角・見せる範囲（x0, y0, x1, y1）
        if key in scene:
            x0, y0, x1, y1 = scene[key]
            assert 0 <= x0 < x1 <= 100 and 0 <= y0 < y1 <= 100
    if "view" in scene:   # 縦横の比を変えない（太陽や岩の形が歪まないように）
        x0, y0, x1, y1 = scene["view"]
        assert abs((x1 - x0) - (y1 - y0)) < .01
    for m in scene.get("mend", []):   # すき間を横の板の模様で埋める所
        assert len(m["from"]) == 2 and len(m["area"]) % 2 == 0 and len(m["area"]) >= 6
        assert all(0 <= x <= 100 for x in m["area"])


def test_backdrop_photos_exist_with_credits():
    """/live が敷く写真は、置き場にあり、出どころと利用条件が書いてある（CC BY / BY-SA は表示が条件）"""
    page = view.LIVE_PAGE.read_text(encoding="utf-8")
    names = re.findall(r'"/live/backdrop/([a-z0-9-]+\.jpg)"', page)
    credits = (view.BACKDROP / "README.md").read_text(encoding="utf-8")
    assert len(names) == 2
    for n in names:
        assert (view.BACKDROP / n).is_file(), n
        assert n in credits and "CC BY" in credits, n


def test_live_view_is_big_and_full_speed_while_app_view_is_thinned():
    import shutil, time

    class Fake(view.Camera):   # 2304×1296・15 枚／秒の試験の絵（実物のカメラは使わない）
        sharp = True

        def cmd(self):
            return [shutil.which("ffmpeg"), "-hide_banner", "-loglevel", "error", "-re", "-f", "lavfi",
                    "-i", "testsrc2=size=2304x1296:rate=15", "-f", "image2pipe", "-vcodec", "mjpeg", "-q:v", "3", "-"]

    cam = Fake("fake", 15, 960, idle=0.5)
    cam.view_fps = 5
    app, live = cam.view(), cam.view(live=True)
    assert app is not live and app.every == 0.2 and live.every == 0
    counts, sizes = {}, {}

    def watch(name, v):
        n, t0 = 0, time.monotonic()
        for f in v.frames():
            sizes[name] = jpeg_size(f)
            n += 1
            if time.monotonic() - t0 > 2.0:
                break
        counts[name] = n
    import threading
    app.join()
    live.join()
    try:
        ts = [threading.Thread(target=watch, args=(k, v)) for k, v in (("app", app), ("live", live))]
        [t.start() for t in ts]
        [t.join(10) for t in ts]
    finally:
        app.leave()
        live.leave()
    assert sizes == {"app": (960, 540), "live": (1920, 1080)}
    assert 6 <= counts["app"] <= 14, counts     # 2秒で 5 枚／秒前後
    assert counts["live"] >= 2 * counts["app"], counts   # ライブは間引かない


def test_live_page_reads_the_stream_as_plain_bytes():
    """Safari とアプリの中（WebKit）は multipart/x-mixed-replace を 1 枚ずつの応答に分けてしまい、
    fetch で続けて読めない。/live は as=bytes で受け、見る口は中身はそのままで種類だけ変える"""
    page = (pathlib.Path(view.__file__).parent / "live.html").read_text(encoding="utf-8")
    assert "as=bytes&" in page and "0xff, 0xd8" in page   # 区切りは JPEG の印で切る（種類の名前に頼らない）
    sent = {}

    class Fake:
        def __init__(self):
            self.wfile = type("W", (), {"write": lambda _, b: sent.setdefault("body", b)})()
        send_response = lambda self, code: sent.setdefault("code", code)
        send_header = lambda self, k, v: sent.setdefault(k, v)
        end_headers = lambda self: None

    class Cam:
        def join(self): pass
        def leave(self): pass
        def frames(self): yield b"\xff\xd8x\xff\xd9"

    stream = view.make_handler(view.config(), []).stream
    for plain, ctype in ((True, "application/octet-stream"), (False, "multipart/x-mixed-replace; boundary=frame")):
        sent.clear()
        stream(Fake(), Cam(), plain)
        assert sent["Content-Type"] == ctype and b"\xff\xd8x\xff\xd9" in sent["body"]
