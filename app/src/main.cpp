// SPDX-License-Identifier: GPL-3.0-or-later
#include "moyuconfig.h"
#include "systemhelper.h"

#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QUrl>

int main(int argc, char *argv[])
{
    QCoreApplication::setAttribute(Qt::AA_EnableHighDpiScaling);
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("ubports-moyu"));
    app.setOrganizationName(QStringLiteral("xyz.birdzhang.moyu"));

    QQuickStyle::setStyle(QStringLiteral("Suru"));

    MoyuConfig config;
    MoyuSystemHelper systemHelper;

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("moyuConfig"), &config);
    engine.rootContext()->setContextProperty(QStringLiteral("systemHelper"), &systemHelper);
    const QByteArray clickDir = qgetenv("MOYU_CLICK_DIR");
    const QString qmlPath = clickDir.isEmpty()
        ? QStringLiteral("/usr/share/ubports-moyu/qml/Main.qml")
        : QString::fromUtf8(clickDir) + QStringLiteral("/share/qml/Main.qml");
    engine.load(QUrl::fromLocalFile(qmlPath));

    if (engine.rootObjects().isEmpty()) {
        return -1;
    }
    return app.exec();
}
