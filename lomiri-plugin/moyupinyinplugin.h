// SPDX-License-Identifier: GPL-3.0-or-later
#ifndef MOYU_PINYIN_PLUGIN_H
#define MOYU_PINYIN_PLUGIN_H

#include "abstractlanguageplugin.h"
#include "languageplugininterface.h"
#include "moyurimeadapter.h"

#include <QObject>
#include <QStringList>
#include <QThread>

class ChineseLanguageFeatures;

class MoyuPinyinPlugin : public AbstractLanguagePlugin
{
    Q_OBJECT
    Q_PLUGIN_METADATA(IID "org.qt-project.Qt.Examples.PinyinPlugin" FILE "pinyinplugin.json")
    Q_INTERFACES(LanguagePluginInterface)

public:
    explicit MoyuPinyinPlugin(QObject *parent = nullptr);
    ~MoyuPinyinPlugin() override;

    void predict(const QString &surroundingLeft, const QString &preedit) override;
    void wordCandidateSelected(QString word) override;
    AbstractLanguageFeatures *languageFeature() override;

    void spellCheckerSuggest(const QString &word, int limit) override
    {
        Q_UNUSED(word);
        Q_UNUSED(limit);
    }
    void addToSpellCheckerUserWordList(const QString &word) override { Q_UNUSED(word); }
    bool setLanguage(const QString &languageId, const QString &pluginPath) override
    {
        Q_UNUSED(languageId);
        Q_UNUSED(pluginPath);
        return false;
    }

signals:
    void newPredictionSuggestions(QString word, QStringList suggestions);
    void parsePredictionText(QString surroundingLeft, QString preedit);
    void candidateSelected(QString word);

public slots:
    void finishedProcessing(QString word, QStringList suggestions);

private:
    QThread *m_thread = nullptr;
    MoyuRimeAdapter *m_adapter = nullptr;
    ChineseLanguageFeatures *m_features = nullptr;
    QString m_nextSurrounding;
    QString m_nextWord;
    bool m_processingWord = false;
};

#endif
