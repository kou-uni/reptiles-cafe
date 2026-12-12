# Reptiles Cafe（iPhone アプリ）

部屋の温度・3匹の様子・カメラ・エアコンを1画面で。中身は母艦の見る口（`iot/view.py`）から読む。

## 組む

```sh
cd app
echo 'RC_SERVER_URL = http:/$()/<母艦の tailnet の住所>:8831' > Local.xcconfig   # リポジトリには入れない
xcodegen generate
open ReptilesCafe.xcodeproj
```

- 起動引数 `-demo` で見本の値（カメラは絵）。`-demo -cold`（寒い）、`-demo -offline`（届かない）も見られる
- アイコンは `tools/make-icon.sh` で描き直す。Grok の絵（`art/grok/`）から子を切り抜いて、顔をそのまま大きく出す。昼・夜（ダーク）・色付き用の3枚を書く。案は3つ（a＝とろび1匹・b＝おるすばんの3匹の寝顔・c＝かすれの顔のぞき）で、いまは c。ほかの案は `ICON=a tools/make-icon.sh`。引数に出し先を渡すと、3案をホーム画面の大きさに並べた見本も出る（いまの見本：[docs/design/icon-proof.jpg](../docs/design/icon-proof.jpg)）

## 決まり

- 開いたら映る（カメラをボタンにしない）。映すのは見えている1台だけで、アプリが裏に回ったら切る
- 映像は保存しない。届かないときは、最後に見えた値を「控え」として薄く出す
- エアコンは「最後に送った命令」しか出さない（赤外線は届いたか分からない）
