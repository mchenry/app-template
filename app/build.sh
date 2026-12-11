#!/bin/bash
# Builds "<APP_NAME>.app" in the project folder from App.swift. Double-click it to start everything;
# it's also the window ./run.sh --app opens. Needs Xcode or its Command Line Tools (swiftc).
# run.sh calls this when the app is missing or out of date.
#
# Icon: app/icon.png (a square PNG, 1024x1024 is best; drawn by make_icon.py). Replace it to change
# the icon. Without it, the app gets the standard blank icon.
set -e
cd "$(dirname "$0")"
root="$(cd .. && pwd)"
source "$root/config.sh"
out="$root/$APP_NAME.app"
id="local.$(echo "$APP_NAME" | tr '[:upper:] ' '[:lower:]-').app"
rm -rf build "$out"
mkdir -p "$out/Contents/MacOS" "$out/Contents/Resources"

icon_entry=""
if [ -f icon.png ]; then
  mkdir -p build/App.iconset
  for s in 16 32 128 256 512; do
    sips -z $s $s icon.png --out "build/App.iconset/icon_${s}x${s}.png" >/dev/null
    sips -z $((s * 2)) $((s * 2)) icon.png --out "build/App.iconset/icon_${s}x${s}@2x.png" >/dev/null
  done
  iconutil -c icns build/App.iconset -o "$out/Contents/Resources/App.icns"
  icon_entry="<key>CFBundleIconFile</key><string>App</string>"
fi

cat > "$out/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>$APP_NAME</string>
  <key>CFBundleDisplayName</key><string>$APP_NAME</string>
  <key>CFBundleIdentifier</key><string>$id</string>
  <key>CFBundleExecutable</key><string>$APP_NAME</string>
  $icon_entry
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>AppProjectRoot</key><string>$root</string>
  <key>AppPort</key><string>$APP_PORT</string>
  <key>LSMinimumSystemVersion</key><string>12.3</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSAppTransportSecurity</key><dict><key>NSAllowsLocalNetworking</key><true/></dict>
</dict>
</plist>
EOF

swiftc -O -o "$out/Contents/MacOS/$APP_NAME" App.swift
codesign --force --sign - "$out" >/dev/null 2>&1 || true   # ad-hoc signature, for this Mac
rm -rf build
echo "built $out"
