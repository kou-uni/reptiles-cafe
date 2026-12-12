#!/bin/zsh
# アイコンを描き直す：tools/make-icon.sh [見本の出し先] [顔の一覧の出し先]
#   昼・夜（ダーク）・色付き用の3枚を AppIcon に書く。子は Grok の絵（art/grok/）から切り抜く。小道具は描かない
#   案は3つ（tools/icon/main.swift の Plan.all）。a＝とろび1匹 / b＝おるすばんの3匹の寝顔 / c＝かすれの顔のぞき（採用）
#   ほかの案で書くときは ICON=a tools/make-icon.sh
#   見本は3案を並べて、ホーム画面の大きさに縮めて角を丸めたもの（明るい壁紙・暗い壁紙・色付き）。.jpg ならJPEGで書く
set -e
cd "$(dirname "$0")/.."
pick=${ICON:-c}
build=$(mktemp -d)
for f in Sources/Design/Theme.swift Sources/Design/Critter.swift; do
  sed '/^#Preview/,$d' "$f" > "$build/$(basename $f)"   # #Preview はコマンドラインの swiftc では組めない
done
swiftc -O -o "$build/icon" "$build"/Theme.swift "$build"/Critter.swift tools/icon/main.swift 2>&1 | grep -v "warning:" || true
set=Resources/Assets.xcassets/AppIcon.appiconset
"$build/icon" icon $pick ../art/grok $set
[ -n "$1" ] && "$build/icon" proof ../art/grok $pick "$1"
[ -n "$2" ] && "$build/icon" sheet "$2"
rm -rf "$build"
