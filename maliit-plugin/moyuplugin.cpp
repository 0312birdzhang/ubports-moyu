// SPDX-License-Identifier: GPL-3.0-or-later
#include "moyuplugin.h"
#include "moyuinputmethod.h"

MoyuPlugin::MoyuPlugin(QObject *parent)
    : QObject(parent)
{
}

QString MoyuPlugin::name() const
{
    return QStringLiteral("UbportsMoyuKeyboard");
}

MAbstractInputMethod *MoyuPlugin::createInputMethod(MAbstractInputMethodHost *host)
{
    return new MoyuInputMethod(host);
}

QSet<Maliit::HandlerState> MoyuPlugin::supportedStates() const
{
    return QSet<Maliit::HandlerState>() << Maliit::OnScreen;
}
