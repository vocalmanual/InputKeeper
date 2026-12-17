#!/bin/zsh
# InputKeeper.app 빌드 스크립트
set -e
cd "$(dirname "$0")"
APP=InputKeeper.app
rm -rf $APP
mkdir -p $APP/Contents/MacOS $APP/Contents/Resources
swiftc -O -swift-version 5 main.swift -o $APP/Contents/MacOS/InputKeeper \
  -framework Cocoa -framework Carbon -framework ServiceManagement

# 앱 아이콘 (AppIcon.icns가 없을 때만 새로 생성)
if [[ ! -f AppIcon.icns ]]; then
  TMP=$(mktemp -d)
  swift make_icon.swift $TMP/icon_1024.png
  ICONSET=$TMP/AppIcon.iconset; mkdir -p $ICONSET
  for s in 16 32 128 256 512; do
    sips -z $s $s $TMP/icon_1024.png --out $ICONSET/icon_${s}x${s}.png >/dev/null
    sips -z $((s*2)) $((s*2)) $TMP/icon_1024.png --out $ICONSET/icon_${s}x${s}@2x.png >/dev/null
  done
  iconutil -c icns $ICONSET -o AppIcon.icns
  rm -rf $TMP
fi
cp AppIcon.icns $APP/Contents/Resources/
# 메뉴 문구 번역 (macOS 언어 설정에 맞춰 자동 선택, 없는 언어는 영어)
cp -R Localizations/*.lproj $APP/Contents/Resources/

cat > $APP/Contents/Info.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>com.local.InputKeeper</string>
  <key>CFBundleName</key><string>InputKeeper</string>
  <key>CFBundleExecutable</key><string>InputKeeper</string>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.1</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
PLIST
codesign --force --sign - $APP
echo "빌드 완료: $(pwd)/$APP"
