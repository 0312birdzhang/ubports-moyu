// SPDX-License-Identifier: GPL-3.0-or-later
#ifndef MOYU_PLUGIN_H
#define MOYU_PLUGIN_H

#include <maliit/plugins/inputmethodplugin.h>
#include <QObject>

class MoyuPlugin : public QObject, public Maliit::Plugins::InputMethodPlugin
{
    Q_OBJECT
    Q_INTERFACES(Maliit::Plugins::InputMethodPlugin)
    Q_PLUGIN_METADATA(IID "org.maliit.plugins.InputMethodPlugin/1.1")

public:
    explicit MoyuPlugin(QObject *parent = nullptr);
    ~MoyuPlugin() override = default;

    QString name() const override;
    MAbstractInputMethod *createInputMethod(MAbstractInputMethodHost *host) override;
    QSet<Maliit::HandlerState> supportedStates() const override;
};

#endif
