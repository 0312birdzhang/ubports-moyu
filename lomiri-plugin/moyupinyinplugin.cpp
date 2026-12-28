// SPDX-License-Identifier: GPL-3.0-or-later
#include "moyupinyinplugin.h"
#include "chineselanguagefeatures.h"

MoyuPinyinPlugin::MoyuPinyinPlugin(QObject *parent)
    : AbstractLanguagePlugin(parent)
    , m_features(new ChineseLanguageFeatures)
{
    m_thread = new QThread();
    m_adapter = new MoyuRimeAdapter();
    m_adapter->moveToThread(m_thread);
    connect(m_thread, &QThread::finished, m_adapter, &QObject::deleteLater);

    connect(m_adapter, &MoyuRimeAdapter::newPredictionSuggestions,
            this, &MoyuPinyinPlugin::finishedProcessing);
    connect(this, &MoyuPinyinPlugin::parsePredictionText,
            m_adapter, &MoyuRimeAdapter::parse);
    connect(this, &MoyuPinyinPlugin::candidateSelected,
            m_adapter, &MoyuRimeAdapter::wordCandidateSelected);

    m_thread->start();
}

MoyuPinyinPlugin::~MoyuPinyinPlugin()
{
    m_thread->quit();
    m_thread->wait();
    delete m_thread;
    delete m_features;
}

void MoyuPinyinPlugin::predict(const QString &surroundingLeft, const QString &preedit)
{
    m_nextSurrounding = surroundingLeft;
    m_nextWord = preedit;
    if (!m_processingWord) {
        m_processingWord = true;
        Q_EMIT parsePredictionText(surroundingLeft, preedit);
    }
}

void MoyuPinyinPlugin::wordCandidateSelected(QString word)
{
    Q_EMIT candidateSelected(word);
}

AbstractLanguageFeatures *MoyuPinyinPlugin::languageFeature()
{
    return m_features;
}

void MoyuPinyinPlugin::finishedProcessing(QString word, QStringList suggestions)
{
    Q_EMIT newPredictionSuggestions(word, suggestions);
    if (word != m_nextWord) {
        Q_EMIT parsePredictionText(m_nextSurrounding, m_nextWord);
    } else {
        m_processingWord = false;
    }
}
