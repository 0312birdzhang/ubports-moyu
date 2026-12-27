// SPDX-License-Identifier: GPL-3.0-or-later
#ifndef MOYU_INPUT_METHOD_H
#define MOYU_INPUT_METHOD_H

#include "moyuconfig.h"

#include <maliit/plugins/abstractinputmethod.h>
#include <maliit/plugins/abstractinputmethodhost.h>
#include <QQuickView>
#include <QScopedPointer>

class MoyuInputMethod : public MAbstractInputMethod
{
    Q_OBJECT
    Q_PROPERTY(int screenWidth READ screenWidth NOTIFY screenGeometryChanged)
    Q_PROPERTY(int screenHeight READ screenHeight NOTIFY screenGeometryChanged)
    Q_PROPERTY(bool isLandscape READ isLandscape NOTIFY screenGeometryChanged)
    Q_PROPERTY(QString surroundingText READ surroundingText NOTIFY surroundingTextChanged)
    Q_PROPERTY(int cursorPosition READ cursorPosition NOTIFY surroundingTextChanged)
    Q_PROPERTY(int contentType READ contentType NOTIFY inputHintsChanged)
    Q_PROPERTY(bool hiddenText READ hiddenText NOTIFY inputHintsChanged)
    Q_PROPERTY(bool predictionEnabled READ predictionEnabled NOTIFY inputHintsChanged)
    Q_PROPERTY(bool active READ active NOTIFY activeChanged)

public:
    explicit MoyuInputMethod(MAbstractInputMethodHost *host);
    ~MoyuInputMethod() override;

    void show() override;
    void hide() override;
    void setPreedit(const QString &preeditString, int cursorPos) override;
    void switchContext(Maliit::SwitchDirection direction, bool enableAnimation) override;
    QList<MAbstractInputMethod::MInputMethodSubView> subViews(
        Maliit::HandlerState state = Maliit::OnScreen) const override;
    void setActiveSubView(const QString &subViewId,
                          Maliit::HandlerState state = Maliit::OnScreen) override;
    QString activeSubView(Maliit::HandlerState state = Maliit::OnScreen) const override;
    void handleFocusChange(bool focusIn) override;
    void handleAppOrientationChanged(int angle) override;
    void update() override;
    void reset() override;

    int screenWidth() const;
    int screenHeight() const;
    bool isLandscape() const;
    QString surroundingText() const { return m_surroundingText; }
    int cursorPosition() const { return m_cursorPosition; }
    int contentType() const { return m_contentType; }
    bool hiddenText() const { return m_hiddenText; }
    bool predictionEnabled() const { return m_predictionEnabled; }
    bool active() const { return m_active; }

    Q_INVOKABLE void commit(const QString &text);
    Q_INVOKABLE void sendPreedit(const QString &text);
    Q_INVOKABLE void sendKeyEvent(int qtKey, const QString &text = QString(), int modifiers = 0);
    Q_INVOKABLE void requestHide();
    Q_INVOKABLE void updateKeyboardHeight(int height);
    Q_INVOKABLE void switchToSystemKeyboard();

signals:
    void screenGeometryChanged();
    void surroundingTextChanged();
    void inputHintsChanged();
    void activeChanged();
    void resetRequested();

private:
    void syncScreenGeometry();
    void syncHostState();
    void applyInputRegion(int height);

    QScopedPointer<QQuickView> m_view;
    MoyuConfig m_config;
    QString m_activeSubView = QStringLiteral("moyu");
    QString m_surroundingText;
    int m_cursorPosition = 0;
    int m_contentType = Maliit::FreeTextContentType;
    bool m_hiddenText = false;
    bool m_predictionEnabled = true;
    bool m_active = false;
    int m_screenWidth = 1080;
    int m_screenHeight = 2400;
    int m_keyboardHeight = 0;
};

#endif
