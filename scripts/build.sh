#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build"
APP="$BUILD_DIR/MacKit.app"
BUNDLE_ID="com.hongmono.mackit"
VERSION="${MACKIT_VERSION:-0.1.0}"
BUILD="${MACKIT_BUILD:-1}"

# 서명 ID는 저장소에 두지 않는다. 환경 변수나 커밋하지 않는 scripts/signing.local 에서 읽는다.
# 같은 Developer ID 로 서명해야 재빌드해도 손쉬운 사용(TCC) 권한이 유지된다.
# MACKIT_SIGN_IDENTITY=- 는 ad-hoc 서명이며, 그 빌드는 실행할 때마다 권한을 다시 받아야 한다(CI 용).
if [[ -z "${MACKIT_SIGN_IDENTITY:-}" && -f "$ROOT_DIR/scripts/signing.local" ]]; then
    # shellcheck source=/dev/null
    source "$ROOT_DIR/scripts/signing.local"
fi
SIGN_IDENTITY="${MACKIT_SIGN_IDENTITY:-}"
if [[ -z "$SIGN_IDENTITY" ]]; then
    echo "Error: 서명 ID가 없다. MACKIT_SIGN_IDENTITY 를 설정하거나 scripts/signing.local 에 적는다." >&2
    echo "       예: echo 'MACKIT_SIGN_IDENTITY=<security find-identity -v -p codesigning 의 해시>' > scripts/signing.local" >&2
    echo "       ad-hoc 빌드: MACKIT_SIGN_IDENTITY=- scripts/build.sh" >&2
    exit 1
fi
if [[ "$SIGN_IDENTITY" != "-" ]] && ! security find-identity -v -p codesigning 2>/dev/null | grep -q "$SIGN_IDENTITY"; then
    echo "Error: 서명 ID $SIGN_IDENTITY 를 키체인에서 찾을 수 없다." >&2
    exit 1
fi

echo "==> [1/2] swift build -c release"
(cd "$ROOT_DIR" && swift build -c release)

echo "==> [2/2] 패키징 및 서명: $APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
# 실행 중인 바이너리를 덮어쓰면 커널이 프로세스를 죽이므로 지우고 새로 복사한다.
rm -f "$APP/Contents/MacOS/MacKit"
cp "$ROOT_DIR/.build/release/MacKit" "$APP/Contents/MacOS/MacKit"
chmod +x "$APP/Contents/MacOS/MacKit"

ICONSET="$(mktemp -d)/AppIcon.iconset"
mkdir -p "$ICONSET"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" "$ROOT_DIR/assets/AppIcon.png" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
    sips -z "$((size * 2))" "$((size * 2))" "$ROOT_DIR/assets/AppIcon.png" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$(dirname "$ICONSET")"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key><string>ko</string>
    <key>CFBundleDisplayName</key><string>MacKit</string>
    <key>CFBundleExecutable</key><string>MacKit</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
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

if [[ "$SIGN_IDENTITY" == "-" ]]; then
    codesign --force --sign - --identifier "$BUNDLE_ID" "$APP"
else
    codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" --identifier "$BUNDLE_ID" "$APP"
fi
codesign --verify --deep --strict --verbose "$APP"
echo "Built: $APP"
