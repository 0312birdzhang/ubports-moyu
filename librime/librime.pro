TEMPLATE = subdirs

SUBDIRS += engine backend plugin
engine.file = engine/engine.pro
backend.file = backend/backend.pro
plugin.file = plugin/plugin.pro
backend.depends = engine
plugin.depends = engine
