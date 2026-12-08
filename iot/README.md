# 見張り（ラズパイ常駐）

ラズパイがセンサーを24時間読み、外れたら母艦経由でスタックチャンにしゃべらせる。
スタックチャンが持ち出し中・書き換え中でも、測定と記録は止まらない。

```
センサー ──I2C── ラズパイ（sensor_hub.py）──HTTP── 母艦の console ── スタックチャン（声）
                      └─ ~/reptiles-env/日付.csv（生データ。git に入れない）
```

## 配線（M5Stack ENV III → ラズパイ）

Grove ケーブルの片側をジャンパー線（メス）に替えてつなぐ。**電源は 3.3V から取る**（5V だと信号線も 5V に引き上げられ、ラズパイの GPIO を傷めるおそれがある）。

| Grove の線 | ラズパイのピン |
|---|---|
| 赤（VCC） | 1番（3.3V） |
| 黒（GND） | 6番（GND） |
| 黄（SDA） | 3番（GPIO2 / SDA） |
| 白（SCL） | 5番（GPIO3 / SCL） |

`sudo raspi-config` → Interface → I2C を有効にし、`i2cdetect -y 1` で `44` が出れば見えている。

## 動かす

```bash
pip install smbus2
python3 iot/sensor_hub.py --once     # 1回測って表示
python3 iot/sensor_hub.py --dry-run  # 常駐。知らせる文だけ表示
python3 iot/sensor_hub.py            # 常駐。外れが5分続いたらスタックチャンが話す
```

知らせ先はリポジトリの外に置く: `~/.config/reptiles/speak-url` と `speak-token`（[notify.py](notify.py)）。
閾値はケージごとに [cages.toml](cages.toml)。値が10分来なければ「見張れていない」と知らせる。

ENV III（SHT30）はアドレスが 0x44 固定なので、同じものを2個つなぐときはもう1個を 0x45 に変えるか、別のバスに分ける。
