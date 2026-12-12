#!/bin/zsh
# アイコンを描き直す：tools/make-icon.sh [見本の出し先] [顔の一覧の出し先]
#   昼・夜（ダーク）・色付き用の3枚を AppIcon に書く。とろびは Grok の絵（art/grok/torobi.jpg）から切り抜く
#   見本は、ホーム画面の大きさに縮めて角を丸めたもの（明るい壁紙と暗い壁紙の上）
set -e
cd "$(dirname "$0")/.."
build=$(mktemp -d)
for f in Sources/Design/Theme.swift Sources/Design/Critter.swift; do
  sed '/^#Preview/,$d' "$f" > "$build/$(basename $f)"   # #Preview はコマンドラインの swiftc では組めない
done
swiftc -O -o "$build/icon" "$build"/Theme.swift "$build"/Critter.swift tools/icon/main.swift 2>&1 | grep -v "warning:" || true
set=Resources/Assets.xcassets/AppIcon.appiconset
"$build/icon" icon ../art/grok/torobi.jpg $set
[ -n "$1" ] && "$build/icon" proof $set "$1"
[ -n "$2" ] && "$build/icon" sheet "$2"
rm -rf "$build"
