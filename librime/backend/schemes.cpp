// SPDX-License-Identifier: GPL-3.0-or-later
#include "rimebackend.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QSaveFile>

QJsonArray RimeBackend::installedSchemes() const
{
    QJsonArray result;
    const QDir data(QString::fromUtf8(sharedDataDirectory));
    const QDir manifests(data.filePath(QStringLiteral("schemes")));
    for (const QString &name : manifests.entryList({QStringLiteral("*.json")}, QDir::Files, QDir::Name)) {
        QFile file(manifests.filePath(name));
        if (!file.open(QIODevice::ReadOnly))
            continue;
        const QJsonObject info = QJsonDocument::fromJson(file.readAll()).object();
        const QString id = info.value(QStringLiteral("id")).toString();
        // The catalog is an explicit runtime contract, not an arbitrary schema importer.
        if (info.value(QStringLiteral("format")).toInt() != 1 ||
                (id != QStringLiteral("moyu_pinyin") && id != QStringLiteral("moyu_wubi86") &&
                 id != QStringLiteral("moyu_t9") && id != QStringLiteral("moyu_english")))
            continue;
        if (!QFileInfo::exists(data.filePath(id + QStringLiteral(".schema.yaml"))) ||
                !QFileInfo::exists(data.filePath(id + QStringLiteral(".dict.yaml"))))
            continue;
        result.append(info);
    }
    return result;
}

QJsonObject RimeBackend::schemeInfo(const QString &id) const
{
    for (const QJsonValue &value : installedSchemes()) {
        const QJsonObject info = value.toObject();
        if (info.value(QStringLiteral("id")).toString() == id)
            return info;
    }
    return QJsonObject();
}

QString RimeBackend::inputSchemes()
{
    return QString::fromUtf8(QJsonDocument(installedSchemes()).toJson(QJsonDocument::Compact));
}

QString RimeBackend::inputScheme()
{
    if (!schemeInfo(chineseScheme).isEmpty())
        return chineseScheme;
    for (const QJsonValue &value : installedSchemes()) {
        const QJsonObject info = value.toObject();
        if (info.value(QStringLiteral("type")).toString() != QStringLiteral("english"))
            return info.value(QStringLiteral("id")).toString();
    }
    return QString();
}

bool RimeBackend::isWubi() const
{
    return chineseScheme == QStringLiteral("moyu_wubi86");
}

bool RimeBackend::isT9() const
{
    return chineseScheme == QStringLiteral("moyu_t9");
}

bool RimeBackend::isPinyin() const
{
    return chineseScheme == QStringLiteral("moyu_pinyin");
}

QString RimeBackend::dictionaryId() const
{
    return chineseScheme;
}

QString RimeBackend::extensionSchemaId() const
{
    return isWubi() ? QStringLiteral("moyu_wubi_extra")
                    : isT9() ? QStringLiteral("moyu_t9_extra") : QStringLiteral("moyu_extra");
}

QString RimeBackend::activeSchema() const
{
    if (englishMode)
        return QStringLiteral("moyu_english");
    return isPinyin() && fuzzyPinyin ? QStringLiteral("moyu_pinyin_fuzzy") : chineseScheme;
}

bool RimeBackend::saveInputScheme()
{
    if (!QDir().mkpath(QString::fromUtf8(userDataDirectory)))
        return false;
    QSaveFile file(QString::fromUtf8(userDataDirectory) + QStringLiteral("/moyu-state.json"));
    const QByteArray data = QJsonDocument(QJsonObject{
        {QStringLiteral("chineseScheme"), chineseScheme}
    }).toJson(QJsonDocument::Compact);
    return file.open(QIODevice::WriteOnly) && file.write(data) == data.size() && file.commit();
}

bool RimeBackend::setInputScheme(const QString &id)
{
    const QJsonObject info = schemeInfo(id);
    if (info.isEmpty() || info.value(QStringLiteral("type")).toString() == QStringLiteral("english") ||
            !pinyinString(false).isEmpty())
        return false;
    if (chineseScheme == id && ready)
        return saveInputScheme();
    const QString previous = chineseScheme;
    destroySession();
    chineseScheme = id;
    if (init() && saveInputScheme())
        return true;
    destroySession();
    chineseScheme = previous;
    init();
    return false;
}

bool RimeBackend::deployInstalledSchemas()
{
    // Each data package owns its catalog entry. No package overwrites schema_list.
    const QDir directory(QString::fromUtf8(sharedDataDirectory));
    for (const QJsonValue &value : installedSchemes()) {
        for (const QJsonValue &schema : value.toObject().value(QStringLiteral("schemas")).toArray()) {
            const QString id = schema.toString();
            if (id.isEmpty() || id.contains(QLatin1Char('/')) || id.contains(QLatin1Char('\\')) ||
                    !api->deploy_schema(directory.filePath(id + QStringLiteral(".schema.yaml")).toUtf8().constData()))
                return false;
        }
    }
    return true;
}
