nativeRoot = $$absolute_path(../../.rime-build, $$PWD)
INCLUDEPATH += $$PWD $$nativeRoot/source/librime/src $$nativeRoot/source/librime/include \
    $$nativeRoot/build/librime/src $$nativeRoot/prefix/include
LIBS += -L$$absolute_path(../engine, $$PWD) -lmoyu-rime
isEmpty(MOYU_ENGINE_LIBDIR): MOYU_ENGINE_LIBDIR = $$[QT_INSTALL_LIBS]/ubports-moyu
QMAKE_RPATHDIR += $$MOYU_ENGINE_LIBDIR
