// SPDX-License-Identifier: GPL-3.0-or-later
#include "systemhelper.h"

#include <QDir>
#include <QFile>
#include <QProcess>
#include <QStandardPaths>
#include <QTextStream>

namespace {
QString runCapture(const QString &program, const QStringList &args)
{
    QProcess p;
    p.start(program, args);
    p.waitForFinished(5000);
    return QString::fromUtf8(p.readAllStandardOutput()).trimmed();
}
}

MoyuSystemHelper::MoyuSystemHelper(QObject *parent)
    : QObject(parent)
{
}

QString MoyuSystemHelper::maliitConfPath() const
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
           + QStringLiteral("/maliit.org/server.conf");
}

bool MoyuSystemHelper::moyuActive() const
{
    const QString enabled = runCapture(QStringLiteral("gsettings"),
                                       {QStringLiteral("get"),
                                        QStringLiteral("com.lomiri.keyboard.maliit"),
                                        QStringLiteral("enabled-languages")});
    return enabled.contains(QStringLiteral("'zh-moyu'"));
}

bool MoyuSystemHelper::setActiveMaliitPlugin(const QString &)
{
    return true;
}

bool MoyuSystemHelper::enableMoyuKeyboard()
{
    const QByteArray clickDirEnv = qgetenv("MOYU_CLICK_DIR");
    if (!clickDirEnv.isEmpty()) {
        const QString clickDir = QString::fromUtf8(clickDirEnv);
        // 1. Install user-level D-Bus service file (no root needed)
        const QString dbusDir = QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation)
                                + QStringLiteral("/dbus-1/services");
        QDir().mkpath(dbusDir);
        QFile svc(dbusDir + QStringLiteral("/xyz.birdzhang.moyu.Rime.service"));
        if (svc.open(QIODevice::WriteOnly | QIODevice::Truncate | QIODevice::Text)) {
            QTextStream out(&svc);
            out << "[D-BUS Service]\n";
            out << "Name=xyz.birdzhang.moyu.Rime\n";
            out << "Exec=" << clickDir << "/rime-daemon.sh\n";
            svc.close();
        }
        // 2. Register Click plugin path with lomiri-keyboard via gsettings
        const QString pluginPath = clickDir + QStringLiteral("/lib/lomiri-keyboard/plugins/");
        const QString pathsArg = QStringLiteral("['/custom/share/maliit/plugins/com/ubuntu/lib/', '%1']")
                                     .arg(pluginPath);
        QProcess::execute(QStringLiteral("gsettings"),
                          {QStringLiteral("set"),
                           QStringLiteral("com.lomiri.keyboard.maliit"),
                           QStringLiteral("plugin-paths"),
                           pathsArg});
    }

    // 3. Add zh-moyu to enabled-languages and set active-language
    QString enabled = runCapture(QStringLiteral("gsettings"),
                                 {QStringLiteral("get"),
                                  QStringLiteral("com.lomiri.keyboard.maliit"),
                                  QStringLiteral("enabled-languages")});
    if (!enabled.contains(QStringLiteral("'zh-moyu'"))) {
        if (enabled.endsWith(QLatin1Char(']'))) {
            enabled.chop(1);
            if (enabled.length() > 1) {
                enabled += QStringLiteral(", ");
            }
            enabled += QStringLiteral("'zh-moyu']");
        } else {
            enabled = QStringLiteral("['en', 'emoji', 'zh-moyu']");
        }
        QProcess::execute(QStringLiteral("gsettings"),
                          {QStringLiteral("set"),
                           QStringLiteral("com.lomiri.keyboard.maliit"),
                           QStringLiteral("enabled-languages"),
                           enabled});
    }
    QProcess::execute(QStringLiteral("gsettings"),
                      {QStringLiteral("set"),
                       QStringLiteral("com.lomiri.keyboard.maliit"),
                       QStringLiteral("auto-completion"),
                       QStringLiteral("true")});
    QProcess::execute(QStringLiteral("gsettings"),
                      {QStringLiteral("set"),
                       QStringLiteral("com.lomiri.keyboard.maliit"),
                       QStringLiteral("active-language"),
                       QStringLiteral("zh-moyu")});

    QProcess::startDetached(QStringLiteral("systemctl"),
                            {QStringLiteral("--user"),
                             QStringLiteral("restart"),
                             QStringLiteral("maliit-server.service")});
    emit moyuActiveChanged();
    return true;
}

bool MoyuSystemHelper::enableSystemKeyboard()
{
    QString enabled = runCapture(QStringLiteral("gsettings"),
                                 {QStringLiteral("get"),
                                  QStringLiteral("com.lomiri.keyboard.maliit"),
                                  QStringLiteral("enabled-languages")});
    enabled.replace(QStringLiteral(", 'zh-moyu'"), QString());
    enabled.replace(QStringLiteral("'zh-moyu', "), QString());
    enabled.replace(QStringLiteral("'zh-moyu'"), QString());
    if (enabled.isEmpty() || enabled == QStringLiteral("[]")) {
        enabled = QStringLiteral("['en', 'emoji', 'zh-hans']");
    }
    QProcess::execute(QStringLiteral("gsettings"),
                      {QStringLiteral("set"),
                       QStringLiteral("com.lomiri.keyboard.maliit"),
                       QStringLiteral("enabled-languages"),
                       enabled});
    QProcess::execute(QStringLiteral("gsettings"),
                      {QStringLiteral("set"),
                       QStringLiteral("com.lomiri.keyboard.maliit"),
                       QStringLiteral("active-language"),
                       QStringLiteral("en")});
    QProcess::execute(QStringLiteral("gsettings"),
                      {QStringLiteral("set"),
                       QStringLiteral("com.lomiri.keyboard.maliit"),
                       QStringLiteral("plugin-paths"),
                       QStringLiteral("['/custom/share/maliit/plugins/com/ubuntu/lib/']")});

    const QString svcPath = QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation)
                            + QStringLiteral("/dbus-1/services/xyz.birdzhang.moyu.Rime.service");
    QFile::remove(svcPath);

    QProcess::startDetached(QStringLiteral("systemctl"),
                            {QStringLiteral("--user"),
                             QStringLiteral("restart"),
                             QStringLiteral("maliit-server.service")});
    emit moyuActiveChanged();
    return true;
}

void MoyuSystemHelper::refreshStatus()
{
    emit moyuActiveChanged();
}
