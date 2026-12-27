TEMPLATE = lib
TARGET = xyz.birdzhang.moyu.ime
VERSION = 1.0.0
QT += qml quick dbus
CONFIG += qt plugin c++1z

TARGET = $$qtLibraryTarget($$TARGET)
uri = xyz.birdzhang.moyu.ime

HEADERS += plugin.h pinyindecoderservice.h
SOURCES += plugin.cpp pinyindecoderservice.cpp
include(../backend/rimeclient.pri)

qmldir.files = qmldir
qmldir.path = $$[QT_INSTALL_QML]/$$replace(uri, \\., /)
target.path = $$qmldir.path
layoutScript.files = MoyuLayout.js MoyuEmoji.js MoyuPhrases.js MoyuSymbols.js
layoutScript.path = $$qmldir.path
INSTALLS += target qmldir layoutScript

emojiLicense.files = UNICODE-LICENSE.txt
emojiLicense.path = /usr/share/licenses/ubports-moyu/emoji
INSTALLS += emojiLicense
