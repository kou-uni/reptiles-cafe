#!/bin/zsh
# アイコンを描き直す：tools/make-icon.sh [sheet の出し先]
set -e
cd "$(dirname "$0")/.."
build=$(mktemp -d)
for f in Sources/Design/Theme.swift Sources/Design/Critter.swift; do
  sed '/^#Preview/,$d' "$f" > "$build/$(basename $f)"   # #Preview はコマンドラインの swiftc では組めない
done
swiftc -O -o "$build/icon" "$build"/Theme.swift "$build"/Critter.swift tools/icon/main.swift 2>&1 | grep -v "warning:" || true
"$build/icon" icon Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png
[ -n "$1" ] && "$build/icon" sheet "$1"
rm -rf "$build"
