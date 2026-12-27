// SPDX-License-Identifier: GPL-3.0-or-later
#ifndef MOYU_CONFIG_H
#define MOYU_CONFIG_H

#include <QFileSystemWatcher>
#include <QObject>
#include <QSettings>
#include <QString>
#include <QVariant>

class MoyuConfig : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QString inputScheme READ inputScheme WRITE setInputScheme NOTIFY configChanged)
    Q_PROPERTY(bool fuzzyPinyin READ fuzzyPinyin WRITE setFuzzyPinyin NOTIFY configChanged)
    Q_PROPERTY(bool userDictionary READ userDictionary WRITE setUserDictionary NOTIFY configChanged)
    Q_PROPERTY(bool emojiCandidates READ emojiCandidates WRITE setEmojiCandidates NOTIFY configChanged)
    Q_PROPERTY(bool prediction READ prediction WRITE setPrediction NOTIFY configChanged)
    Q_PROPERTY(int layoutPreset READ layoutPreset WRITE setLayoutPreset NOTIFY configChanged)
    Q_PROPERTY(QString keyboardLayout READ keyboardLayout WRITE setKeyboardLayout NOTIFY configChanged)
    Q_PROPERTY(QString quickPhrases READ quickPhrases WRITE setQuickPhrases NOTIFY configChanged)
    Q_PROPERTY(QString recentEmojis READ recentEmojis WRITE setRecentEmojis NOTIFY configChanged)
    Q_PROPERTY(int keyboardHeightScale READ keyboardHeightScale WRITE setKeyboardHeightScale NOTIFY configChanged)
    Q_PROPERTY(QString keyboardTheme READ keyboardTheme WRITE setKeyboardTheme NOTIFY configChanged)
    Q_PROPERTY(bool systemDarkMode READ systemDarkMode NOTIFY configChanged)

public:
    explicit MoyuConfig(QObject *parent = nullptr);

    static QString configFilePath();

    QString inputScheme() const;
    void setInputScheme(const QString &value);

    bool fuzzyPinyin() const;
    void setFuzzyPinyin(bool value);

    bool userDictionary() const;
    void setUserDictionary(bool value);

    bool emojiCandidates() const;
    void setEmojiCandidates(bool value);

    bool prediction() const;
    void setPrediction(bool value);

    int layoutPreset() const;
    void setLayoutPreset(int value);

    QString keyboardLayout() const;
    void setKeyboardLayout(const QString &value);

    QString quickPhrases() const;
    void setQuickPhrases(const QString &value);

    QString recentEmojis() const;
    void setRecentEmojis(const QString &value);

    int keyboardHeightScale() const;
    void setKeyboardHeightScale(int value);

    QString keyboardTheme() const;
    void setKeyboardTheme(const QString &value);
    bool systemDarkMode() const;

    Q_INVOKABLE QVariant getValue(const QString &key, const QVariant &defaultValue = QVariant()) const;
    Q_INVOKABLE void setValue(const QString &key, const QVariant &value);
    Q_INVOKABLE void reload();

signals:
    void configChanged();

private slots:
    void onFileChanged(const QString &path);

private:
    void ensureWatch();
    QString m_path;
    mutable QSettings m_settings;
    QFileSystemWatcher m_watcher;
};

#endif
