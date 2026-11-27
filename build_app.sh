#!/bin/bash
# Builds MIDI2LC.app and an installer DMG (macOS 13+, Xcode command-line tools).
set -e
VERSION="$(tr -d '[:space:]' < VERSION)"        # e.g. 1.0.0-beta  (shown as "1.0.0 Beta")
SHORT="${VERSION%%-*}"                            # 1.0.0
if [[ "$VERSION" == *-* ]]; then SUF="${VERSION#*-}"; LABEL="$SHORT $(echo "${SUF:0:1}" | tr a-z A-Z)${SUF:1}"; else LABEL="$SHORT"; fi   # "1.0.0 Beta"
BUILD="$(git rev-list --count HEAD 2>/dev/null || echo 1)"
swift build -c release
APP=MIDI2LC.app
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/MIDI2LC "$APP/Contents/MacOS/"
make_icon() {
  python3 tools/make_icon.py .icon-1024.png
  mkdir -p .icon.iconset
  for s in 16 32 128 256 512; do
    sips -z $s $s .icon-1024.png --out ".icon.iconset/icon_${s}x${s}.png" >/dev/null
    sips -z $((s*2)) $((s*2)) .icon-1024.png --out ".icon.iconset/icon_${s}x${s}@2x.png" >/dev/null
  done
  iconutil -c icns .icon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
}
( make_icon ) || echo "(icon skipped)"
rm -rf .icon.iconset .icon-1024.png
cat > "$APP/Contents/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>MIDI2LC</string>
<key>CFBundleDisplayName</key><string>MIDI2LC</string>
<key>CFBundleIdentifier</key><string>local.mid2lc</string>
<key>CFBundleExecutable</key><string>MIDI2LC</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$SHORT</string>
<key>MIDI2LCVersionLabel</key><string>$LABEL</string>
<key>CFBundleVersion</key><string>$BUILD</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PL
codesign --force --deep --sign - "$APP" 2>/dev/null || true

# Installer DMG: drag MIDI2LC to Applications
STAGE=.dmg-stage; rm -rf "$STAGE"; mkdir "$STAGE"
cp -R "$APP" "$STAGE/"; ln -s /Applications "$STAGE/Applications"
DMG="MIDI2LC-$VERSION.dmg"; rm -f "$DMG"
hdiutil create -volname "MIDI2LC" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
rm -rf "$STAGE"
echo "Built $APP and $DMG"
echo "Install: open $DMG, then drag MIDI2LC onto Applications."
