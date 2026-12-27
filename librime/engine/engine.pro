TEMPLATE = lib
TARGET = moyu-rime
VERSION = 1.0.0
QT = core dbus
CONFIG += c++1z

include(../backend/rimeengine.pri)

isEmpty(MOYU_ENGINE_LIBDIR): MOYU_ENGINE_LIBDIR = $$[QT_INSTALL_LIBS]/ubports-moyu
target.path = $$MOYU_ENGINE_LIBDIR
INSTALLS += target
