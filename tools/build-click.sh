#!/usr/bin/env bash
set -euo pipefail

# Usage:
#   ./tools/build-click.sh [24.04-2.x | 24.04-1.x | 20.04] [arm64 | armhf]
TARGET_SERIES="${1:-24.04-2.x}"
PKG_ARCH="${2:-arm64}"
PKG_VER="${MOYU_PKG_VER:-0.2.4}"

case "$TARGET_SERIES" in
  24.04-2.x)
    FRAMEWORK="ubuntu-touch-24.04-2.x"
    POLICY_VER="2404.2"
    SUFFIX="ut2404-2x"
    ;;
  24.04-1.x)
    FRAMEWORK="ubuntu-touch-24.04-1.x"
    POLICY_VER="2404.1"
    SUFFIX="ut2404-1x"
    ;;
  20.04)
    FRAMEWORK="ubuntu-sdk-20.04"
    POLICY_VER="20.04"
    SUFFIX="ut2004"
    ;;
  *)
    echo "Unsupported target series: $TARGET_SERIES (use 24.04-2.x, 24.04-1.x, or 20.04)" >&2
    exit 1
    ;;
esac

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STAGE="/tmp/ubports-moyu-click-stage-$SUFFIX"
OUT_DIR="$PROJECT_ROOT/CLICKS"
CLICK_NAME="ubports-moyu.birdzhang_${PKG_VER}_${SUFFIX}_${PKG_ARCH}.click"

echo "=== [1/2] Staging Click $PKG_VER ($FRAMEWORK / policy $POLICY_VER / $PKG_ARCH) ==="
rm -rf "$STAGE"
mkdir -p \
  "$STAGE/bin" \
  "$STAGE/lib/lomiri-keyboard/plugins/zh-moyu" \
  "$STAGE/lib/qml/xyz/birdzhang/moyu/ime" \
  "$STAGE/share/qml" \
  "$STAGE/share/rime" \
  "$STAGE/share/twemoji" \
  "$OUT_DIR"

cat > "$STAGE/manifest.json" <<EOF
{
    "name": "ubports-moyu.birdzhang",
    "description": "墨羽拼音 Ubuntu Touch 版（lomiri-keyboard Rime 雾凇拼音插件）",
    "architecture": "$PKG_ARCH",
    "title": "墨羽拼音",
    "hooks": {
        "ubports-moyu": {
            "apparmor": "ubports-moyu.apparmor",
            "desktop": "ubports-moyu.desktop"
        }
    },
    "version": "$PKG_VER",
    "maintainer": "Moyu IME Porters <moyu@ubports.local>",
    "framework": "$FRAMEWORK"
}
EOF

cat > "$STAGE/ubports-moyu.apparmor" <<EOF
{
    "policy_groups": [
        "networking"
    ],
    "policy_version": $POLICY_VER,
    "template": "unconfined"
}
EOF

cp "$PROJECT_ROOT/click/ubports-moyu.desktop" "$STAGE/"
cp "$PROJECT_ROOT/click/run.sh" "$STAGE/"
cp "$PROJECT_ROOT/click/rime-daemon.sh" "$STAGE/"
sed -i 's/\r$//' "$STAGE/run.sh" "$STAGE/rime-daemon.sh"
chmod 0755 "$STAGE/run.sh" "$STAGE/rime-daemon.sh"
cp "$PROJECT_ROOT/ubports-moyu.png" "$STAGE/"

cp "$PROJECT_ROOT/app/ubports-moyu" "$STAGE/bin/"
cp "$PROJECT_ROOT/librime/backend/ubports-moyu-rime" "$STAGE/bin/"
cp -a "$PROJECT_ROOT/librime/engine/libmoyu-rime.so"* "$STAGE/lib/"
cp "$PROJECT_ROOT/lomiri-plugin/libzh-moyuplugin.so" "$STAGE/lib/lomiri-keyboard/plugins/zh-moyu/"
cp "$PROJECT_ROOT/lomiri-plugin/qml/Keyboard_zh-hans.qml" "$STAGE/lib/lomiri-keyboard/plugins/zh-moyu/Keyboard_zh-moyu.qml"
cp "$PROJECT_ROOT/lomiri-plugin/qml/Keyboard_zh-hans_email.qml" "$STAGE/lib/lomiri-keyboard/plugins/zh-moyu/Keyboard_zh-moyu_email.qml"
cp "$PROJECT_ROOT/lomiri-plugin/qml/Keyboard_zh-hans_url.qml" "$STAGE/lib/lomiri-keyboard/plugins/zh-moyu/Keyboard_zh-moyu_url.qml"
cp "$PROJECT_ROOT/lomiri-plugin/qml/Keyboard_zh-hans_url_search.qml" "$STAGE/lib/lomiri-keyboard/plugins/zh-moyu/Keyboard_zh-moyu_url_search.qml"

cp "$PROJECT_ROOT/librime/plugin/libxyz.birdzhang.moyu.ime.so" "$STAGE/lib/qml/xyz/birdzhang/moyu/ime/"
cp "$PROJECT_ROOT/librime/plugin/qmldir" "$STAGE/lib/qml/xyz/birdzhang/moyu/ime/"
cp "$PROJECT_ROOT/librime/plugin/Moyu"*.js "$STAGE/lib/qml/xyz/birdzhang/moyu/ime/"
cp "$PROJECT_ROOT/librime/plugin/MoyuLayout.js" "$STAGE/share/qml/"
cp "$PROJECT_ROOT/app/qml/Main.qml" "$STAGE/share/qml/"
cp -a "$PROJECT_ROOT/.rime-build/data/." "$STAGE/share/rime/"
cp -a "$PROJECT_ROOT/.rime-build/source/twemoji/assets/72x72" "$STAGE/share/twemoji/"

echo "=== [2/2] Building .click archive ==="
WORK="/tmp/ubports-moyu-click-ar-$SUFFIX"
rm -rf "$WORK"
mkdir -p "$WORK/DEBIAN" "$WORK/data"
cp -a "$STAGE/." "$WORK/data/"
cp "$STAGE/manifest.json" "$WORK/DEBIAN/manifest"
cat > "$WORK/DEBIAN/control" <<EOF
Package: ubports-moyu.birdzhang
Version: $PKG_VER
Click-Version: 0.4
Architecture: $PKG_ARCH
Maintainer: Moyu IME Porters <moyu@ubports.local>
Installed-Size: 60000
Description: 墨羽拼音 Ubuntu Touch 版（lomiri-keyboard Rime 拼音插件）
EOF
(cd "$WORK/data" && find . -type f -printf '%P\0' | xargs -0 md5sum > "$WORK/DEBIAN/md5sums")
echo "2.0" > "$WORK/debian-binary"
echo "0.4" > "$WORK/_click-binary"
tar -czf "$WORK/control.tar.gz" -C "$WORK/DEBIAN" .
tar -czf "$WORK/data.tar.gz" -C "$WORK/data" .
rm -f "$OUT_DIR/$CLICK_NAME"
(cd "$WORK" && ar r "$OUT_DIR/$CLICK_NAME" debian-binary _click-binary control.tar.gz data.tar.gz)
ls -lh "$OUT_DIR/$CLICK_NAME"
