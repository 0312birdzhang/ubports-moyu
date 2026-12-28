// SPDX-License-Identifier: GPL-3.0-or-later
#include "moyurimeadapter.h"

#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusReply>
#include <QDebug>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSettings>
#include <QStandardPaths>

namespace {
QDBusInterface createRimeProxy()
{
    return QDBusInterface(QStringLiteral("xyz.birdzhang.moyu.Rime"),
                          QStringLiteral("/Rime"),
                          QStringLiteral("xyz.birdzhang.moyu.Rime"),
                          QDBusConnection::sessionBus());
}
}

MoyuRimeAdapter::MoyuRimeAdapter(QObject *parent)
    : QObject(parent)
{
}

MoyuRimeAdapter::~MoyuRimeAdapter() = default;

void MoyuRimeAdapter::ensureInit()
{
    if (m_initialized) {
        return;
    }
    QDBusInterface rime = createRimeProxy();
    if (!rime.isValid()) {
        qWarning() << "[zh-moyu] Rime D-Bus interface not valid:" << rime.lastError().message();
        return;
    }
    rime.call(QStringLiteral("init"));
    rime.call(QStringLiteral("setEnglishMode"), false);
    rime.call(QStringLiteral("setInputScheme"), QStringLiteral("moyu_pinyin"));
    syncSettings();
    m_initialized = true;
}

void MoyuRimeAdapter::syncSettings()
{
    QDBusInterface rime = createRimeProxy();
    if (!rime.isValid()) {
        return;
    }
    const QString confPath = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
                             + QStringLiteral("/ubports-moyu/settings.ini");
    QSettings settings(confPath, QSettings::IniFormat);
    rime.call(QStringLiteral("setFuzzyPinyin"), settings.value(QStringLiteral("fuzzyPinyin"), false).toBool());
    rime.call(QStringLiteral("setUserDictionary"), settings.value(QStringLiteral("userDictionary"), true).toBool());
}

void MoyuRimeAdapter::parse(const QString &surroundingLeft, const QString &preedit)
{
    ensureInit();
    QDBusInterface rime = createRimeProxy();
    if (!rime.isValid()) {
        Q_EMIT newPredictionSuggestions(preedit, QStringList());
        return;
    }

    if (preedit.isEmpty()) {
        rime.call(QStringLiteral("resetSearch"));
        m_lastPreedit.clear();
        QDBusReply<QStringList> reply = rime.call(QStringLiteral("predictionList"), surroundingLeft, 24);
        m_lastCandidates = reply.isValid() ? reply.value() : QStringList();
        Q_EMIT newPredictionSuggestions(preedit, m_lastCandidates);
        return;
    }

    m_lastPreedit = preedit;
    QDBusReply<QString> reply = rime.call(QStringLiteral("searchComposition"), preedit.toLower(), 32);
    QStringList suggestions;
    if (reply.isValid()) {
        const QJsonObject obj = QJsonDocument::fromJson(reply.value().toUtf8()).object();
        const QJsonArray arr = obj.value(QStringLiteral("candidates")).toArray();
        suggestions.reserve(arr.size());
        for (const QJsonValue &v : arr) {
            const QString s = v.toString();
            if (!s.isEmpty()) {
                suggestions.append(s);
            }
        }
    }
    m_lastCandidates = suggestions;
    Q_EMIT newPredictionSuggestions(preedit, suggestions);
}

void MoyuRimeAdapter::wordCandidateSelected(const QString &word)
{
    ensureInit();
    QDBusInterface rime = createRimeProxy();
    if (!rime.isValid()) {
        return;
    }
    if (!m_lastPreedit.isEmpty()) {
        const int idx = m_lastCandidates.indexOf(word);
        if (idx >= 0) {
            rime.call(QStringLiteral("chooceCandidate"), idx);
        }
    }
    if (!word.isEmpty()) {
        rime.call(QStringLiteral("recordPrediction"), word);
    }
    rime.call(QStringLiteral("resetSearch"));
    m_lastPreedit.clear();
    m_lastCandidates.clear();
}

void MoyuRimeAdapter::reset()
{
    QDBusInterface rime = createRimeProxy();
    if (rime.isValid()) {
        rime.call(QStringLiteral("resetSearch"));
    }
    m_lastPreedit.clear();
    m_lastCandidates.clear();
}
