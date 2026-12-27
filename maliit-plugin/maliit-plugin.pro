TEMPLATE = lib
TARGET = ubports-moyu-plugin
QT += core gui qml quick dbus
CONFIG += qt plugin c++17 link_pkgconfig
PKGCONFIG += maliit-plugins

HEADERS += \
    moyuconfig.h \
    moyuinputmethod.h \
    moyuplugin.h

SOURCES += \
    moyuconfig.cpp \
    moyuinputmethod.cpp \
    moyuplugin.cpp

target.path = /usr/lib/aarch64-linux-gnu/maliit/plugins
qml.files = qml/* ../librime/plugin/MoyuLayout.js ../librime/plugin/MoyuSymbols.js ../librime/plugin/MoyuEmoji.js ../librime/plugin/MoyuPhrases.js
qml.path = /usr/share/maliit/plugins/ubports-moyu

INSTALLS += target qml
