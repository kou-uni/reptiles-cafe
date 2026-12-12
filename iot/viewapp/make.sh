#!/bin/bash
# Reptiles View.app を組んで ~/Applications に置く（カメラの許可を持つのはこのアプリだけ）。
# 組み直すと署名が変わり、カメラの許可を聞き直されることがある。
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
APP="$HOME/Applications/Reptiles View.app"
mkdir -p "$APP/Contents/MacOS"
swiftc -O "$HERE/main.swift" -o "$APP/Contents/MacOS/ReptilesView"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
 <key>CFBundleIdentifier</key><string>dev.uni.reptiles.view</string>
 <key>CFBundleName</key><string>Reptiles View</string>
 <key>CFBundleExecutable</key><string>ReptilesView</string>
 <key>CFBundlePackageType</key><string>APPL</string>
 <key>CFBundleVersion</key><string>1</string>
 <key>LSUIElement</key><true/>
 <key>NSCameraUsageDescription</key><string>爬虫類の見守り用です。iPhone で見ている間だけ映し、映像は保存しません。音は取りません。</string>
</dict></plist>
PLIST
codesign --force --sign - "$APP"
echo "$APP"
