TEMPLATE = lib
TARGET = zh-moyuplugin
QT += core gui dbus
CONFIG += qt plugin c++17 link_pkgconfig
PKGCONFIG += maliit-plugins

HEADERS += \
    languageplugininterface.h \
    abstractlanguageplugin.h \
    abstractlanguagefeatures.h \
    chineselanguagefeatures.h \
    moyurimeadapter.h \
    moyupinyinplugin.h

SOURCES += \
    abstractlanguageplugin.cpp \
    chineselanguagefeatures.cpp \
    moyurimeadapter.cpp \
    moyupinyinplugin.cpp

target.path = /usr/lib/lomiri-keyboard/plugins/zh-moyu
INSTALLS += target
