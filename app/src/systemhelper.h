// SPDX-License-Identifier: GPL-3.0-or-later
#ifndef MOYU_SYSTEM_HELPER_H
#define MOYU_SYSTEM_HELPER_H

#include <QObject>
#include <QString>

class MoyuSystemHelper : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool moyuActive READ moyuActive NOTIFY moyuActiveChanged)

public:
    explicit MoyuSystemHelper(QObject *parent = nullptr);

    bool moyuActive() const;

    Q_INVOKABLE bool enableMoyuKeyboard();
    Q_INVOKABLE bool enableSystemKeyboard();
    Q_INVOKABLE void refreshStatus();

signals:
    void moyuActiveChanged();

private:
    bool setActiveMaliitPlugin(const QString &pluginSpec);
    QString maliitConfPath() const;
};

#endif
