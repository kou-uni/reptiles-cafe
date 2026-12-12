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
- アイコンは `tools/make-icon.sh` で描き直す（`Sources/Design` の絵と同じ部品から描く）

## 決まり

- 開いたら映る（カメラをボタンにしない）。映すのは見えている1台だけで、アプリが裏に回ったら切る
- 映像は保存しない。届かないときは、最後に見えた値を「控え」として薄く出す
- エアコンは「最後に送った命令」しか出さない（赤外線は届いたか分からない）
