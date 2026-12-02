#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
"$ROOT/build-app.sh"

STAGING="$ROOT/dist/.Keyscape-dmg-stage"
IMAGE="$ROOT/dist/Keyscape-macOS.dmg"
TEMP_IMAGE="$ROOT/dist/.Keyscape-macOS.tmp.dmg"
cleanup() {
  rm -rf "$STAGING" "$TEMP_IMAGE"
}
trap cleanup EXIT
rm -rf "$STAGING"
rm -f "$TEMP_IMAGE"
mkdir -p "$STAGING"
cp -R "$ROOT/dist/Keyscape.app" "$STAGING/Keyscape.app"
ln -s /Applications "$STAGING/Applications"
hdiutil create -volname "Keyscape" -srcfolder "$STAGING" -ov -format UDZO "$TEMP_IMAGE"
mv "$TEMP_IMAGE" "$IMAGE"

echo "Created $IMAGE"
