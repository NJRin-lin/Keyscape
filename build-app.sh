#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT"
export CLANG_MODULE_CACHE_PATH="$ROOT/.clang-module-cache"
ICONSET="$ROOT/dist/.Keyscape.iconset"
cleanup() {
  rm -rf "$ICONSET"
}
trap cleanup EXIT
swift build -c debug \
  --scratch-path "$ROOT/.build" \
  --cache-path "$ROOT/.swiftpm-cache" \
  --manifest-cache local \
  --disable-sandbox

APP="$ROOT/dist/Keyscape.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$ICONSET"
cp "$ROOT/.build/debug/PianoKeys" "$APP/Contents/MacOS/PianoKeys"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
for size in 16 32 128 256 512; do
  doubled=$((size * 2))
  sips -s format png -z "$size" "$size" "$ROOT/Resources/AppIcon.png" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  sips -s format png -z "$doubled" "$doubled" "$ROOT/Resources/AppIcon.png" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
python3 "$ROOT/Scripts/build_icns.py" "$ICONSET" "$APP/Contents/Resources/AppIcon.icns"
printf 'APPL????' > "$APP/Contents/PkgInfo"
chmod +x "$APP/Contents/MacOS/PianoKeys"
codesign --force --deep --sign - "$APP"
codesign --verify --deep --strict "$APP"
echo "Built $APP"
