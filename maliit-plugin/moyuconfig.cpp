// SPDX-License-Identifier: GPL-3.0-or-later
#include "moyuconfig.h"

#include <QDir>
#include <QFileInfo>
#include <QStandardPaths>

QString MoyuConfig::configFilePath()
{
    const QString base = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation);
    const QString dir = base + QStringLiteral("/ubports-moyu");
    QDir().mkpath(dir);
    return dir + QStringLiteral("/settings.ini");
}

MoyuConfig::MoyuConfig(QObject *parent)
    : QObject(parent)
    , m_path(configFilePath())
    , m_settings(m_path, QSettings::IniFormat)
{
    connect(&m_watcher, &QFileSystemWatcher::fileChanged, this, &MoyuConfig::onFileChanged);
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, &MoyuConfig::onFileChanged);
    ensureWatch();
}

void MoyuConfig::ensureWatch()
{
    const QFileInfo fi(m_path);
    const QString dir = fi.absolutePath();
    if (!m_watcher.directories().contains(dir) && QDir(dir).exists()) {
        m_watcher.addPath(dir);
    }
    if (fi.exists() && !m_watcher.files().contains(m_path)) {
        m_watcher.addPath(m_path);
    }
    const QString themeDir = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
                             + QStringLiteral("/lomiri-ui-toolkit");
    const QString themeIni = themeDir + QStringLiteral("/theme.ini");
    if (!m_watcher.directories().contains(themeDir) && QDir(themeDir).exists()) {
        m_watcher.addPath(themeDir);
    }
    if (QFileInfo::exists(themeIni) && !m_watcher.files().contains(themeIni)) {
        m_watcher.addPath(themeIni);
    }
}

void MoyuConfig::onFileChanged(const QString &)
{
    ensureWatch();
    m_settings.sync();
    emit configChanged();
}

void MoyuConfig::reload()
{
    m_settings.sync();
    emit configChanged();
}

QVariant MoyuConfig::getValue(const QString &key, const QVariant &defaultValue) const
{
    return m_settings.value(key, defaultValue);
}

void MoyuConfig::setValue(const QString &key, const QVariant &value)
{
    if (m_settings.value(key) == value) {
        return;
    }
    m_settings.setValue(key, value);
    m_settings.sync();
    ensureWatch();
    emit configChanged();
}

QString MoyuConfig::inputScheme() const
{
    return m_settings.value(QStringLiteral("inputScheme"), QStringLiteral("moyu_pinyin")).toString();
}

void MoyuConfig::setInputScheme(const QString &value)
{
    setValue(QStringLiteral("inputScheme"), value);
}

bool MoyuConfig::fuzzyPinyin() const
{
    return m_settings.value(QStringLiteral("fuzzyPinyin"), false).toBool();
}

void MoyuConfig::setFuzzyPinyin(bool value)
{
    setValue(QStringLiteral("fuzzyPinyin"), value);
}

bool MoyuConfig::userDictionary() const
{
    return m_settings.value(QStringLiteral("userDictionary"), true).toBool();
}

void MoyuConfig::setUserDictionary(bool value)
{
    setValue(QStringLiteral("userDictionary"), value);
}

bool MoyuConfig::emojiCandidates() const
{
    return m_settings.value(QStringLiteral("emojiCandidates"), true).toBool();
}

void MoyuConfig::setEmojiCandidates(bool value)
{
    setValue(QStringLiteral("emojiCandidates"), value);
}

bool MoyuConfig::prediction() const
{
    return m_settings.value(QStringLiteral("prediction"), true).toBool();
}

void MoyuConfig::setPrediction(bool value)
{
    setValue(QStringLiteral("prediction"), value);
}

int MoyuConfig::layoutPreset() const
{
    return m_settings.value(QStringLiteral("layoutPreset"), 0).toInt();
}

void MoyuConfig::setLayoutPreset(int value)
{
    setValue(QStringLiteral("layoutPreset"), value);
}

QString MoyuConfig::keyboardLayout() const
{
    return m_settings.value(QStringLiteral("keyboardLayout"), QString()).toString();
}

void MoyuConfig::setKeyboardLayout(const QString &value)
{
    setValue(QStringLiteral("keyboardLayout"), value);
}

QString MoyuConfig::quickPhrases() const
{
    return m_settings.value(QStringLiteral("quickPhrases"), QString()).toString();
}

void MoyuConfig::setQuickPhrases(const QString &value)
{
    setValue(QStringLiteral("quickPhrases"), value);
}

QString MoyuConfig::recentEmojis() const
{
    return m_settings.value(QStringLiteral("recentEmojis"), QString()).toString();
}

void MoyuConfig::setRecentEmojis(const QString &value)
{
    setValue(QStringLiteral("recentEmojis"), value);
}

int MoyuConfig::keyboardHeightScale() const
{
    return m_settings.value(QStringLiteral("keyboardHeightScale"), 100).toInt();
}

void MoyuConfig::setKeyboardHeightScale(int value)
{
    setValue(QStringLiteral("keyboardHeightScale"), qBound(75, value, 135));
}

QString MoyuConfig::keyboardTheme() const
{
    return m_settings.value(QStringLiteral("keyboardTheme"), QStringLiteral("system")).toString();
}

void MoyuConfig::setKeyboardTheme(const QString &value)
{
    setValue(QStringLiteral("keyboardTheme"), value);
}

bool MoyuConfig::systemDarkMode() const
{
    const QString themeIni = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
                             + QStringLiteral("/lomiri-ui-toolkit/theme.ini");
    QSettings themeSettings(themeIni, QSettings::IniFormat);
    const QString theme = themeSettings.value(QStringLiteral("General/theme")).toString();
    return theme.contains(QStringLiteral("Dark"), Qt::CaseInsensitive);
}
