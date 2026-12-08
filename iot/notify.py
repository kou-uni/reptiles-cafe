"""スタックチャンにしゃべらせる口。母艦の console（POST /api/speak）を叩く。

設定はリポジトリの外に置く（公開リポジトリのため）:
  ~/.config/reptiles/speak-url    例: http://<母艦のIP>:8779/api/speak
  ~/.config/reptiles/speak-token  console の鍵（中身を画面やログに出さない）
"""
import json, pathlib, urllib.parse, urllib.request

CONF = pathlib.Path.home() / ".config" / "reptiles"


def say(text: str, dry: bool = False) -> dict:
    url = (CONF / "speak-url").read_text().strip()
    key = (CONF / "speak-token").read_text().strip()
    body = json.dumps({"script": text, "dry": dry}).encode()
    req = urllib.request.Request(f"{url}?k={urllib.parse.quote(key)}", data=body,
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=10) as r:
        res = json.load(r)
    if not dry and not res.get("device"):  # ok でも実機が居なければ鳴らない
        raise RuntimeError("スタックチャンがつながっていない")
    return res


if __name__ == "__main__":
    import sys
    dry = "--dry" in sys.argv
    text = " ".join(a for a in sys.argv[1:] if a != "--dry") or "テストだよ。"
    r = say(text, dry=dry)
    print({k: r.get(k) for k in ("ok", "device", "state")})
