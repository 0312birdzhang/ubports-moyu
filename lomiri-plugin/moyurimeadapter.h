// SPDX-License-Identifier: GPL-3.0-or-later
#ifndef MOYU_RIME_ADAPTER_H
#define MOYU_RIME_ADAPTER_H

#include <QObject>
#include <QString>
#include <QStringList>

class RimeBackend;

class MoyuRimeAdapter : public QObject
{
    Q_OBJECT

public:
    explicit MoyuRimeAdapter(QObject *parent = nullptr);
    ~MoyuRimeAdapter() override;

public slots:
    void parse(const QString &surroundingLeft, const QString &preedit);
    void wordCandidateSelected(const QString &word);
    void reset();

signals:
    void newPredictionSuggestions(QString word, QStringList suggestions);

private:
    void ensureInit();
    void syncSettings();

    RimeBackend *m_rime = nullptr;
    bool m_initialized = false;
    QStringList m_lastCandidates;
    QString m_lastPreedit;
};

#endif
