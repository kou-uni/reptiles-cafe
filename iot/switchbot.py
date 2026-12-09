#!/usr/bin/env python3
"""SwitchBot の温湿度計を、クラウド API（v1.1）で読む。

鍵はリポジトリの外。母艦ではキーチェーン（サービス reptiles-switchbot、アカウント token / secret）。
キーチェーンに無いときだけ ~/.config/reptiles/switchbot の2行（chmod 600）を読む。
機器の ID も外：cages.toml の device_id_file が指すファイルに1行。

  python3 switchbot.py --list            # 温湿度計の一覧（ID と名前）
  python3 switchbot.py --remotes         # 赤外線リモコンの一覧（エアコンの ID はここ）
  python3 switchbot.py --save <ID> <file> # その ID をファイルに保存
  python3 switchbot.py --read <ID>       # 1回読む

API の上限は1日1万回。1分ごとに読んでも1台で1440回。
"""
import base64, hashlib, hmac, json, pathlib, subprocess, sys, time, urllib.request, uuid

CRED = pathlib.Path.home() / ".config/reptiles/switchbot"
API = "https://api.switch-bot.com/v1.1"
METERS = {"Meter", "MeterPlus", "MeterPro", "MeterPro(CO2)", "WoIOSensor", "Hub 2"}


def _cred():
    def kc(account):
        return subprocess.run(["security", "find-generic-password", "-s", "reptiles-switchbot",
                               "-a", account, "-w"], capture_output=True, text=True,
                              check=True).stdout.strip()
    try:
        return kc("token"), kc("secret")
    except (subprocess.CalledProcessError, FileNotFoundError):
        return tuple(CRED.read_text().split()[:2])


def _get(path, body=None):
    token, secret = _cred()
    t = str(int(time.time() * 1000))
    nonce = uuid.uuid4().hex
    sign = base64.b64encode(hmac.new(secret.encode(), (token + t + nonce).encode(), hashlib.sha256).digest()).decode()
    data = None if body is None else json.dumps(body).encode()
    req = urllib.request.Request(API + path, data=data, headers={
        "Authorization": token, "sign": sign, "t": t, "nonce": nonce,
        "Content-Type": "application/json; charset=utf8"})
    with urllib.request.urlopen(req, timeout=15) as r:
        body = json.load(r)
    if body.get("statusCode") != 100:
        raise IOError(f"SwitchBot API: {body.get('statusCode')} {body.get('message')}")
    return body["body"]


def read(device_id):
    b = _get(f"/devices/{device_id}/status")
    return round(float(b["temperature"]), 2), round(float(b["humidity"]), 1)


def command(device_id, command, parameter="default"):
    """機器に命令を送る。赤外線は一方通行なので、成功しても届いたとは限らない。"""
    return _get(f"/devices/{device_id}/commands",
                {"command": command, "parameter": parameter, "commandType": "command"})


def remotes():
    """Hub に登録した赤外線リモコンの一覧。"""
    return _get("/devices").get("infraredRemoteList", [])


def read_from_file(id_file):
    return read(pathlib.Path(id_file).expanduser().read_text().strip())


def meters():
    return [d for d in _get("/devices")["deviceList"] if d.get("deviceType") in METERS]


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["--list"]:
        for d in meters():
            print(d["deviceId"], d.get("deviceType"), d.get("deviceName"), sep="\t")
    elif a[:1] == ["--remotes"]:
        for d in remotes():
            print(d.get("deviceId"), d.get("remoteType"), d.get("deviceName"), sep="\t")
    elif a[:1] == ["--save"] and len(a) == 3:
        p = pathlib.Path(a[2]).expanduser()
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(a[1] + "\n")
        print("保存:", p)
    elif a[:1] == ["--read"] and len(a) == 2:
        print(*read(a[1]))
    else:
        print(__doc__)
