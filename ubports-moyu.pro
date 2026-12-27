TEMPLATE = subdirs

SUBDIRS += \
    librime \
    maliit-plugin \
    app

maliit-plugin.depends = librime
app.depends = librime
