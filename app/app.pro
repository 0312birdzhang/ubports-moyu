TEMPLATE = app
TARGET = ubports-moyu
QT += core gui qml quick quickcontrols2 dbus
CONFIG += c++17

INCLUDEPATH += ../maliit-plugin

HEADERS += \
    ../maliit-plugin/moyuconfig.h \
    src/systemhelper.h

SOURCES += \
    ../maliit-plugin/moyuconfig.cpp \
    src/systemhelper.cpp \
    src/main.cpp

target.path = /usr/bin

qml.files = qml/* ../librime/plugin/MoyuLayout.js
qml.path = /usr/share/ubports-moyu/qml

desktop.files = ubports-moyu.desktop
desktop.path = /usr/share/applications

icon.files = ../ubports-moyu.png
icon.path = /usr/share/icons/hicolor/86x86/apps

twemojiRoot = $$absolute_path(../.rime-build/source/twemoji, $$PWD)
twemoji.files = $$twemojiRoot/assets/72x72
twemoji.path = /usr/share/ubports-moyu/twemoji
twemojiLicense.files = $$twemojiRoot/LICENSE-GRAPHICS
twemojiLicense.path = /usr/share/licenses/ubports-moyu/twemoji

INSTALLS += target qml desktop icon twemoji twemojiLicense
