# 見張り

## いまの形（2026-12-26）：温湿度は SwitchBot で測る

```
SwitchBot ハブ2（温湿度センサー）─クラウド API─ sensor_hub.py（母艦、1分ごと）─ ~/reptiles-env/日付.csv
                                                    ├─ view.py  → iPhone のアプリ（「部屋 · SwitchBot ハブ2」）
                                                    └─ aircon.py → 暖房のつけ・止め（Hermes の cron）
```

- [cages.toml](cages.toml) の `room` が SwitchBot、`stackchan`（ENV III）は止めた。`[aircon] cage` と `[view] cage` も `room`
- 鍵は母艦のキーチェーン、機器の ID は `~/.config/reptiles/switchbot-room-id`（どちらもリポジトリの外）。アプリは鍵を持たない
- 24時間の線と過去の日は、SwitchBot が届き始める前の分だけ前の温度計（`[view] history`）で埋める
- API は1日1万回まで。1分ごとで1台1440回
- 温湿度計を足したら `python3 iot/switchbot.py --list` で ID を探し、`--save <ID> <file>` で置いて `[[cage]]` を足す

## 前の形（2026-12-09〜12-26）：スタックチャンに温湿度計を挿す（ハンダなし）

ENV III をスタックチャンの Grove Port A に挿し、母艦が gateway 越しに読む。ラズパイは要らない。

```
ENV III ─Grove─ スタックチャン ─Wi-Fi─ gateway（母艦）─┬─ sensor_hub.py  1分ごとに読む・記録・外れたら話す
                                                     └─ voice_qa.py    頭をポンと触ると聞いて、答える
```

- **知らせる**：外れが続いたら、スタックチャンが話す（[cages.toml](cages.toml) の `stackchan`。閾値は未確認の仮置き）
- **聞くと答える**：頭をポンと軽く触る（1.5秒以下）→「なあに？」→「温度は？」「湿度どう？」「様子は？」。
  聞き取れなければ「もういっかい」と返すので、もう一度ポンとして聞き直す。長く撫でるのは今までどおりの反応
- **気持ちのある声**：文頭の絵文字が顔と声の気持ちになる（😊ちょうどいい／😲暑い／😢寒い・乾燥／🤔湿りすぎ）。
  声はスタックチャンの既定（いまは VOICEVOX。顔だけ変わる）。`REPTILES_VOICE=irodori` で Ono_Anna（Qwen3-TTS、声にも気持ちがのる）。
  Anna が鳴らないときは VOICEVOX で言い直すので、知らせは落ちない
- **部屋の暖房（試運転中）**：[aircon.py](aircon.py) が同じ記録の温度で判断し、Hub 2 の赤外線でエアコンをつけ・止める。
  回すのは Hermes の cron（2時間ごと。冷え始めてからつくまで最大2時間遅れる）、知らせは Slack。Slack で「部屋の温度は？」「暖房つけて」「止めて」とも頼める。
  規則は [cages.toml](cages.toml) の `[aircon]`。Hub 2 にエアコンを登録して実機で確かめるまでは送らない → [#2](https://github.com/kou-uni/reptiles-cafe/issues/2)
- 聞き取りは、踊り（beat mode）が録り続けている音の直近を切り出して文字にする。踊りは止めない

```bash
PY=~/stackchan-lab/.venv/bin/python      # mcp と faster-whisper が入っている
$PY iot/stackchan_link.py                 # いまの温度と湿度
$PY iot/sensor_hub.py --once              # 1回測って記録
$PY iot/voice_qa.py --text 温度は？        # 聞き取りを飛ばして答えさせる（--dry で声なし）
$PY iot/voice_qa.py --ask-now             # 触らずに1回聞く
$PY -m pytest tests -q                    # 答えの組み立ての試験
```

母艦では launchd で常駐（`com.uni.reptiles.hub` と `com.uni.reptiles.voiceqa`、ログは `~/Library/Logs/reptiles/`）。

## ラズパイで見張る形（変換ケーブルが届いたら）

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

## 見る口（view.py）：iPhone から温度とカメラを見る

母艦の Mac で常駐させ、iPhone のアプリ（`app/`）か Safari から、**Tailscale の中だけ**で見る。

```sh
sh iot/viewapp/make.sh          # カメラの許可を持つ専用アプリを組む（最初の1回。許可はこのアプリにだけ付く）
python3 iot/view.py install     # 常駐（launchd）。外すのは uninstall
```

- カメラは `cages.toml` の `[[view.camera]]` に並べる（名前は `ffmpeg -f avfoundation -list_devices true -i ""`）
- スタックチャンの目も並べられる（`kind = "stackchan"`）。見ている間だけ gateway の take_photo を回す（既定5秒に1枚。`interval` で変える）。首は動かさない。
  写真は gateway のメモリに数秒だけ置かれ、`127.0.0.1:8776/capture/<id>` から1回だけ受け取る。gateway がファイルに保存して返してきたら受け取らずに止める
- 口：`/env.json`（温度と湿度の24時間の線・エアコンの最後の命令と送った記録・記録がある日・カメラの一覧）、`/day/<YYYY-MM-DD>.json`（過去の1日）、`/animals.json`、`/cam/<n>.mjpg`、`/live`（下）、`POST /aircon`

### ケージの代わりの画面（`/live`）

大きな画面に、ケージを全面で映す（バーチャルケージ）。`http://<Mac の tailnet の住所>:8831/live` を開くだけ。

- 何も置かない（時計・ボタンなし）。止まっても黒くせず最後の1枚を残し、裏でつなぎ直す。止まって 8 秒ほどで、下に小さく理由を出す
- `/live` は Tapo を映す（カメラの並びが変わっても URL は同じ）。別のカメラは `/live/<n>`。全体を入れるなら `?fit=contain`
- `?lite=1` は軽い映像（アプリと同じ 960 幅・5 枚／秒、約 3 Mbps）。`?app=1` はアプリの中から開いたしるし（字は出さず、映っているか・理由をアプリへ伝える）
- 映像は `/cam/<n>.mjpg?as=bytes` で受ける。iPhone・Mac の通信（CFNetwork）は `multipart/x-mixed-replace` を1枚ずつの応答に分けてしまい、
  Safari とアプリの中では fetch で続けて読めず映らなかった（12/20、Chromium では起きない）。中身は同じで、種類の名前だけ変える
- Tapo は天井から逆さに付けているので、`cages.toml` の `rotate = 180` でカメラから受けた所で回す（アプリの「のぞく」も同じ向きになる）。
  上下だけ返すと左右が鏡になるので 180° 回す。カメラが焼き込む時刻とロゴは逆さのまま残るので、消すなら Tapo アプリの表示の設定で
- Tapo からは `fps = 15` で受ける。`/live` は 1920 幅・15 枚／秒のまま、アプリには `[view] fps`（5）に間引いて渡す。
  **重さ（12/20 実測）：** `/live` 1本で約 5 MB/秒（40 Mbps 前後。岩の壁の細かい模様で JPEG が重い）。Mac 側は ffmpeg 合わせて1コアの半分ほど
- 見る端末も tailnet に入っている必要がある（待ち受けは tailnet だけ）。画面が暗くならないよう、端末側の自動ロック・省電力を切る
- **背景の差し替え（12/20）：** 白い壁・天井・床を、フトアゴのふるさと（中央オーストラリアの乾いた林・低木の草原・岩場）の**写真**に替える。
  空と遠くの岩山（カタ・ジュタ）と木は 1 枚、地面は赤い砂利とスピニフェクスの草の 1 枚（どちらも CC BY 系。出典と条件は [backdrop/README.md](backdrop/README.md)）。
  はじめは絵をその場で描いていたが、安っぽく見えたので写真にした（12/20）。写真の地平線を映像の地平線（`horizon`）に合わせ、彩度を少し落とす。
  出どころ：[Australian Museum](https://australian.museum/learn/animals/reptiles/central-bearded-dragon/)・
  [Animal Diversity Web](https://animaldiversity.org/accounts/Pogona_vitticeps)。
  天井のライトは器具ごと空に替え、そこに太陽（まぶしい芯・にじみ・光の筋・レンズの映り込み）を描く。強さは本物のライトの明るさに
  合わせるので、ライトが消えれば太陽も消える。ライトのまわりでも、岩の上端から 1% までは暖かい色（フトアゴ）を残す。形は `cages.toml` の `[view.camera.scene]`
  （画面の %）。その形の中の冷たい色（白・灰・青）だけを替えるので、岩・コルク・フトアゴ（暖かい色）は形にかかっても残る。
  奥の板は岩山に見せる：上の縁に起伏とぎざぎざの尾根を足し、上の左右の角は削って空にし、その下から裾を地面へ広げる（足す所は板の映像の別の所を写し、
  右上からの光で陰をつける。裾の低い所は板の中で折り返して写す。岩の頭を写すと灰色の三角になる）。床の形は映像の色から測った（下の端から床の色が続く所をたどる）。ライトやカメラの色合いで黄ばんだ白も床・壁として替える。
  板の根元のすき間は `mend` で横の板の模様を写して埋める（砂を見せると尖った切れ込みに見える）。
  `shade`（左下の洞くつの中）は替えずに、元の映像を影の中の砂の色に染めるだけ。影で色が抜けるので、隠れた子まで床と見なされて消えていた。
  夜（赤外線で色が消える）は 2 秒かけて元の映像に戻す。`?bg=off` で元の映像。WebGL が無い端末や、写真が読めないときは黙って元の映像。
  **カメラを動かしたら形を測り直す。**
  カメラが焼き込む時刻・ロゴは消せない（白い字は替わるが、黒い縁取りと、岩やコルクの上に重なる所は残る。Tapo アプリで表示を切るのがいちばん）
- エアコンの記録は `~/.local/state/reptiles/aircon-events.jsonl`（誰が送ったか：auto＝母艦の自動／app＝アプリ／hand＝Slack・端末）。
  **リモコンや SwitchBot のアプリで直接いじった分は残らない**（赤外線は一方通行で、エアコンの状態は読めない）
- **映すのは、見ている人がいる間だけ。** 最後の1人が閉じて5秒でカメラを止める。映像は保存しない（メモリに最新の1枚だけ）。音は取らない
- 待ち受けは tailnet の住所だけ。相手も 100.64.0.0/10 だけ通す。Funnel には出さない
- 開けたのに1枚も来ないカメラは `error: "映像が届いていない"` を返す（Dell WB7022 で実測。AVFoundation で直接読んでも 0 枚だった）
