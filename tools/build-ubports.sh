#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
JOBS="${MOYU_BUILD_JOBS:-$(nproc)}"
STAGE_DIR="/tmp/ubports-moyu-stage"
OUT_DIR="$PROJECT_ROOT/DEBS"
PKG_NAME="ubports-moyu"
PKG_VER="0.1.1"
PKG_ARCH="arm64"

echo "=== [1/4] Building Rime native libraries & dictionaries ==="
MOYU_BUILD_JOBS="$JOBS" bash "$PROJECT_ROOT/tools/build-rime.sh"

echo "=== [2/4] Building ubports-moyu (librime, maliit-plugin, app) ==="
cd "$PROJECT_ROOT"
qmake -qt=qt5 ubports-moyu.pro
make -j"$JOBS"

echo "=== [3/4] Staging installation ==="
rm -rf "$STAGE_DIR" "$OUT_DIR"
mkdir -p "$STAGE_DIR/DEBIAN" "$OUT_DIR"
make INSTALL_ROOT="$STAGE_DIR" install

cat > "$STAGE_DIR/DEBIAN/control" <<EOF
Package: $PKG_NAME
Version: $PKG_VER
Section: utils
Priority: optional
Architecture: $PKG_ARCH
Maintainer: Moyu IME Porters <moyu@ubports.local>
Depends: maliit-server-qt5, libmaliit-plugins2, libqt5core5t64, libqt5dbus5t64, libqt5gui5-gles | libqt5gui5, libqt5qml5, libqt5quick5-gles | libqt5quick5, libqt5quickcontrols2-5, qml-module-qtquick-controls2-suru, libyaml-cpp0.8, libfontconfig1
Description: Moyu Rime Input Method for Ubuntu Touch (Lomiri / Maliit)
 墨羽输入法 Ubuntu Touch 移植版，基于 Rime 引擎与雾凇拼音词库，
 提供独立 Maliit 键盘插件与设置管理应用。
EOF

cat > "$STAGE_DIR/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
ldconfig || true
EOF
chmod 0755 "$STAGE_DIR/DEBIAN/postinst"

echo "=== [4/4] Building Debian package ==="
dpkg-deb --build --root-owner-group "$STAGE_DIR" "$OUT_DIR/${PKG_NAME}_${PKG_VER}_${PKG_ARCH}.deb"
ls -lh "$OUT_DIR/${PKG_NAME}_${PKG_VER}_${PKG_ARCH}.deb"
