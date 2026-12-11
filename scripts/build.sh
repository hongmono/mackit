#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build"
APP="$BUILD_DIR/MacKit.app"
BUNDLE_ID="com.hongmono.mackit"
VERSION="0.1.0"
BUILD="1"

# 고정 Developer ID 로 서명해야 재빌드해도 Accessibility(TCC) 권한이 유지된다.
SIGN_IDENTITY="${MACKIT_SIGN_IDENTITY:-<YOUR_DEVELOPER_ID_HASH>}"

echo "==> [1/2] swift build -c release"
(cd "$ROOT_DIR" && swift build -c release)

echo "==> [2/2] 패키징 및 서명: $APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
# 실행 중인 바이너리를 덮어쓰면 커널이 프로세스를 죽이므로 지우고 새로 복사한다.
rm -f "$APP/Contents/MacOS/MacKit"
cp "$ROOT_DIR/.build/release/MacKit" "$APP/Contents/MacOS/MacKit"
chmod +x "$APP/Contents/MacOS/MacKit"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key><string>ko</string>
    <key>CFBundleDisplayName</key><string>MacKit</string>
    <key>CFBundleExecutable</key><string>MacKit</string>
    <key>CFBundleIdentifier</key><string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
    <key>CFBundleName</key><string>MacKit</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>${VERSION}</string>
    <key>CFBundleVersion</key><string>${BUILD}</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

if security find-identity -v -p codesigning 2>/dev/null | grep -q "$SIGN_IDENTITY"; then
    codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" --identifier "$BUNDLE_ID" "$APP"
else
    echo "Warning: 서명 ID $SIGN_IDENTITY 없음, ad-hoc 서명 사용 (재빌드마다 권한 재승인 필요)"
    codesign --force --sign - --identifier "$BUNDLE_ID" "$APP"
fi
codesign --verify --verbose "$APP"
echo "Built: $APP"
