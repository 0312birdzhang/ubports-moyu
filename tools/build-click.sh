#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STAGE="/tmp/ubports-moyu-click-stage"
OUT_DIR="$PROJECT_ROOT/CLICKS"
CLICK_NAME="ubports-moyu.birdzhang_0.1.2_arm64.click"

echo "=== [1/3] Rebuilding ubports-moyu binaries ==="
cd "$PROJECT_ROOT"
make -j8

echo "=== [2/3] Staging Click package layout ==="
rm -rf "$STAGE"
mkdir -p \
  "$STAGE/bin" \
  "$STAGE/lib/maliit/plugins" \
  "$STAGE/lib/qml/xyz/birdzhang/moyu/ime" \
  "$STAGE/share/maliit" \
  "$STAGE/share/qml" \
  "$STAGE/share/rime" \
  "$STAGE/share/twemoji" \
  "$OUT_DIR"

cp "$PROJECT_ROOT/click/manifest.json" "$STAGE/"
cp "$PROJECT_ROOT/click/ubports-moyu.apparmor" "$STAGE/"
cp "$PROJECT_ROOT/click/ubports-moyu.desktop" "$STAGE/"
cp "$PROJECT_ROOT/click/run.sh" "$STAGE/"
chmod 0755 "$STAGE/run.sh"
cp "$PROJECT_ROOT/ubports-moyu.png" "$STAGE/"

cp "$PROJECT_ROOT/app/ubports-moyu" "$STAGE/bin/"
cp "$PROJECT_ROOT/librime/backend/ubports-moyu-rime" "$STAGE/bin/"
cp -a "$PROJECT_ROOT/librime/engine/libmoyu-rime.so"* "$STAGE/lib/"
cp "$PROJECT_ROOT/maliit-plugin/libubports-moyu-plugin.so" "$STAGE/lib/maliit/plugins/"
cp "$PROJECT_ROOT/librime/plugin/libxyz.birdzhang.moyu.ime.so" "$STAGE/lib/qml/xyz/birdzhang/moyu/ime/"
cp "$PROJECT_ROOT/librime/plugin/qmldir" "$STAGE/lib/qml/xyz/birdzhang/moyu/ime/"
cp "$PROJECT_ROOT/librime/plugin/Moyu"*.js "$STAGE/lib/qml/xyz/birdzhang/moyu/ime/"
cp "$PROJECT_ROOT/librime/plugin/Moyu"*.js "$STAGE/share/maliit/"
cp "$PROJECT_ROOT/maliit-plugin/qml/MoyuKeyboard.qml" "$STAGE/share/maliit/"
cp "$PROJECT_ROOT/app/qml/Main.qml" "$STAGE/share/qml/"
cp -a "$PROJECT_ROOT/.rime-build/data/." "$STAGE/share/rime/"
cp -a "$PROJECT_ROOT/.rime-build/source/twemoji/assets/72x72" "$STAGE/share/twemoji/"

echo "=== [3/3] Building .click package ==="
if command -v click >/dev/null 2>&1; then
  click build --no-validate "$STAGE" -o "$OUT_DIR"
else
  # Build standard Click package (ar archive: debian-binary + control.tar.gz + data.tar.gz)
  WORK="/tmp/ubports-moyu-click-ar"
  rm -rf "$WORK"
  mkdir -p "$WORK/DEBIAN" "$WORK/data"
  cp -a "$STAGE/." "$WORK/data/"
  cp "$STAGE/manifest.json" "$WORK/DEBIAN/manifest"
  cat > "$WORK/DEBIAN/control" <<'EOF'
Package: ubports-moyu.birdzhang
Version: 0.1.2
Click-Version: 0.4
Architecture: arm64
Maintainer: Moyu IME Porters <moyu@ubports.local>
Installed-Size: 60000
Description: 墨羽输入法 Ubuntu Touch 版（基于 Rime 引擎与雾凇词库）
EOF
  (cd "$WORK/data" && find . -type f -printf '%P\0' | xargs -0 md5sum > "$WORK/DEBIAN/md5sums")
  echo "2.0" > "$WORK/debian-binary"
  echo "0.4" > "$WORK/_click-binary"
  tar -czf "$WORK/control.tar.gz" -C "$WORK/DEBIAN" .
  tar -czf "$WORK/data.tar.gz" -C "$WORK/data" .
  rm -f "$OUT_DIR/$CLICK_NAME"
  (cd "$WORK" && ar r "$OUT_DIR/$CLICK_NAME" debian-binary _click-binary control.tar.gz data.tar.gz)
fi
ls -lh "$OUT_DIR/$CLICK_NAME"
