// SPDX-License-Identifier: GPL-3.0-or-later
#include "systemhelper.h"

#include <QDir>
#include <QFile>
#include <QProcess>
#include <QSettings>
#include <QStandardPaths>
#include <QTextStream>

MoyuSystemHelper::MoyuSystemHelper(QObject *parent)
    : QObject(parent)
{
}

QString MoyuSystemHelper::maliitConfPath() const
{
    const QString base = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation);
    const QString dir = base + QStringLiteral("/maliit.org");
    QDir().mkpath(dir);
    return dir + QStringLiteral("/server.conf");
}

bool MoyuSystemHelper::moyuActive() const
{
    QSettings settings(maliitConfPath(), QSettings::IniFormat);
    settings.beginGroup(QStringLiteral("maliit"));
    const QString active = settings.value(QStringLiteral("onscreen/active")).toString();
    settings.endGroup();
    return active.contains(QStringLiteral("libubports-moyu-plugin.so"));
}

bool MoyuSystemHelper::setActiveMaliitPlugin(const QString &pluginSpec)
{
    const QString configBase = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation);
    const QString dropInDir = configBase + QStringLiteral("/systemd/user/maliit-server.service.d");
    const QString dropInFile = dropInDir + QStringLiteral("/ubports-moyu.conf");

    const QByteArray clickDirEnv = qgetenv("MOYU_CLICK_DIR");
    const bool enablingMoyu = pluginSpec.contains(QStringLiteral("libubports-moyu-plugin.so"));

    if (enablingMoyu && !clickDirEnv.isEmpty()) {
        const QString clickDir = QString::fromUtf8(clickDirEnv);
        QDir().mkpath(dropInDir);
        QFile f(dropInFile);
        if (f.open(QIODevice::WriteOnly | QIODevice::Truncate | QIODevice::Text)) {
            QTextStream out(&f);
            out << "[Service]\n";
            out << "Environment=MALIIT_SERVER_PLUGINS_DIR=" << clickDir
                << "/lib/maliit/plugins:/usr/lib/aarch64-linux-gnu/maliit/plugins\n";
            out << "Environment=QML2_IMPORT_PATH=" << clickDir << "/lib/qml\n";
            out << "Environment=LD_LIBRARY_PATH=" << clickDir << "/lib\n";
            out << "Environment=MOYU_CLICK_DIR=" << clickDir << "\n";
            out << "Environment=MOYU_RIME_DATA_DIR=" << clickDir << "/share/rime\n";
            out << "Environment=MOYU_TWEMOJI_DIR=" << clickDir << "/share/twemoji/72x72\n";
            out << "Environment=MOYU_RIME_BIN=" << clickDir << "/bin/ubports-moyu-rime\n";
            f.close();
        }
    } else if (!enablingMoyu) {
        QFile::remove(dropInFile);
    }

    QSettings settings(maliitConfPath(), QSettings::IniFormat);
    settings.beginGroup(QStringLiteral("maliit"));
    settings.setValue(QStringLiteral("onscreen/enabled"), pluginSpec);
    settings.setValue(QStringLiteral("onscreen/active"), pluginSpec);
    settings.endGroup();
    settings.sync();

    QProcess::startDetached(QStringLiteral("/bin/sh"),
                            QStringList() << QStringLiteral("-c")
                                          << QStringLiteral("systemctl --user daemon-reload && systemctl --user restart maliit-server.service"));
    emit moyuActiveChanged();
    return true;
}

bool MoyuSystemHelper::enableMoyuKeyboard()
{
    return setActiveMaliitPlugin(QStringLiteral("libubports-moyu-plugin.so:moyu"));
}

bool MoyuSystemHelper::enableSystemKeyboard()
{
    return setActiveMaliitPlugin(QStringLiteral("liblomiri-keyboard-plugin.so:en"));
}

void MoyuSystemHelper::refreshStatus()
{
    emit moyuActiveChanged();
}
