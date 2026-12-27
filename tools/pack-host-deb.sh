#!/usr/bin/env bash
set -euo pipefail
STAGE=/srv/ubports-arm64/tmp/ubports-moyu-stage
cp /mnt/d/code/ubports-moyu/maliit-plugin/qml/MoyuKeyboard.qml "$STAGE/usr/share/maliit/plugins/ubports-moyu/MoyuKeyboard.qml"
cp /mnt/d/code/ubports-moyu/app/qml/KeyboardLayoutEditor.qml "$STAGE/usr/share/ubports-moyu/qml/KeyboardLayoutEditor.qml"
cp /mnt/d/code/ubports-moyu/app/qml/Main.qml "$STAGE/usr/share/ubports-moyu/qml/Main.qml"
mkdir -p "$STAGE/DEBIAN" /mnt/d/code/ubports-moyu/DEBS
cat > "$STAGE/DEBIAN/control" <<'EOF'
Package: ubports-moyu
Version: 0.1.6
Section: utils
Priority: optional
Architecture: arm64
Maintainer: Moyu IME Porters <moyu@ubports.local>
Depends: maliit-server-qt5, libmaliit-plugins2, libqt5core5t64, libqt5dbus5t64, libqt5gui5-gles | libqt5gui5, libqt5qml5, libqt5quick5-gles | libqt5quick5, libqt5quickcontrols2-5, qml-module-qtquick-controls2-suru, libyaml-cpp0.8, libfontconfig1
Description: Moyu Rime Input Method for Ubuntu Touch (Lomiri / Maliit)
 墨羽输入法 Ubuntu Touch 移植版，基于 Rime 引擎与雾凇拼音词库，
 提供独立 Maliit 键盘插件与设置管理应用。
EOF
cat > "$STAGE/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
ldconfig || true
EOF
chmod 0755 "$STAGE/DEBIAN" "$STAGE/DEBIAN/postinst"
dpkg-deb --build --root-owner-group "$STAGE" /mnt/d/code/ubports-moyu/DEBS/ubports-moyu_0.1.6_arm64.deb
ls -lh /mnt/d/code/ubports-moyu/DEBS/ubports-moyu_0.1.6_arm64.deb
