#!/bin/sh
set -e
APP_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
export MOYU_CLICK_DIR="$APP_DIR"
export MOYU_RIME_DATA_DIR="$APP_DIR/share/rime"
export MOYU_TWEMOJI_DIR="$APP_DIR/share/twemoji/72x72"
export MOYU_RIME_BIN="$APP_DIR/bin/ubports-moyu-rime"
export QML2_IMPORT_PATH="$APP_DIR/lib/qml${QML2_IMPORT_PATH:+:$QML2_IMPORT_PATH}"
export LD_LIBRARY_PATH="$APP_DIR/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$APP_DIR/bin/ubports-moyu" "$@"
