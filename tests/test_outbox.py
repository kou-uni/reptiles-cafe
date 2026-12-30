import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "iot"))
import outbox, sensor_hub


def test_put_then_drain_once(tmp_path):
    p = tmp_path / "u.jsonl"
    outbox.put("寒いよ", path=p); outbox.put("見張れていません", path=p)
    out = outbox.drain(p)
    assert len(out) == 2 and out[0].startswith("寒いよ") and out[1].startswith("見張れていません")
    assert outbox.drain(p) == []


def test_broken_line_is_skipped(tmp_path):
    p = tmp_path / "u.jsonl"
    p.write_text("こわれた行\n", encoding="utf-8"); outbox.put("寒いよ", path=p)
    assert len(outbox.drain(p)) == 1


def test_failed_voice_goes_to_outbox(tmp_path, monkeypatch):
    class Dead:
        @staticmethod
        def say(_): raise RuntimeError("No ESP32 device connected")
    monkeypatch.setitem(sys.modules, "stackchan_link", Dead)
    monkeypatch.setattr(sensor_hub, "NOTIFY", "gateway")
    monkeypatch.setattr(outbox, "FILE", tmp_path / "u.jsonl")
    sensor_hub.notify("寒いよ", dry=False)
    assert outbox.drain()[0].startswith("寒いよ")
    sensor_hub.notify("寒いよ", dry=True)
    assert outbox.drain() == []
