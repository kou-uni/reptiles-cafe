"""声で届かなかった知らせの置き場。置くのは sensor_hub.py、拾うのは aircon.py --tick（10分ごと、Slack に届く）。

2026-12-31：スタックチャンが外れている間、「見張れていません」が29件すべて失敗し、誰にも届いていなかった。
"""
import datetime as dt, json, os, pathlib, time

FILE = pathlib.Path(os.environ.get("REPTILES_STATE_DIR",
                                   pathlib.Path.home() / ".local/state/reptiles")) / "undelivered.jsonl"


def put(text, now=None, path=None):
    path = path or FILE
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("a", encoding="utf-8") as f:
        f.write(json.dumps({"t": int(now or time.time()), "text": text}, ensure_ascii=False) + "\n")


def drain(path=None):
    """たまった知らせを古い順に1行ずつ返し、空にする。先に名前を変えるので、読む間に置かれた分は次の回に残る"""
    path = path or FILE
    taken = path.with_suffix(".taken")
    try:
        path.replace(taken)
    except FileNotFoundError:
        return []
    out = []
    for line in taken.read_text(encoding="utf-8").splitlines():
        try:
            m = json.loads(line)
            out.append(f"{m['text']}（{dt.datetime.fromtimestamp(m['t']):%H:%M}、声では届かなかった）")
        except (ValueError, KeyError, TypeError):
            continue
    taken.unlink()
    return out
