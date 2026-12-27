// SPDX-License-Identifier: GPL-3.0-or-later
#include "moyuinputmethod.h"

#include <QColor>
#include <QCoreApplication>
#include <QDebug>
#include <QFile>
#include <QGuiApplication>
#include <QKeyEvent>
#include <QProcess>
#include <QQmlContext>
#include <QQmlEngine>
#include <QRegion>
#include <QScreen>
#include <QSettings>
#include <QStandardPaths>
#include <QUrl>

MoyuInputMethod::MoyuInputMethod(MAbstractInputMethodHost *host)
    : MAbstractInputMethod(host)
    , m_view(new QQuickView())
{
    syncScreenGeometry();

    m_view->setColor(Qt::transparent);
    m_view->setResizeMode(QQuickView::SizeRootObjectToView);
    m_view->setFlags(Qt::FramelessWindowHint | Qt::WindowDoesNotAcceptFocus);

    QQmlContext *ctx = m_view->rootContext();
    ctx->setContextProperty(QStringLiteral("maliitBridge"), this);
    ctx->setContextProperty(QStringLiteral("moyuConfig"), &m_config);

    host->registerWindow(m_view.data(), Maliit::PositionCenterBottom);

    const QByteArray clickDir = qgetenv("MOYU_CLICK_DIR");
    const QString qmlPath = clickDir.isEmpty()
        ? QStringLiteral("/usr/share/maliit/plugins/ubports-moyu/MoyuKeyboard.qml")
        : QString::fromUtf8(clickDir) + QStringLiteral("/share/maliit/MoyuKeyboard.qml");
    m_view->setSource(QUrl::fromLocalFile(qmlPath));

    if (m_view->status() == QQuickView::Error) {
        qWarning() << "[ubports-moyu] QML load errors:" << m_view->errors();
    }

    if (QScreen *screen = QGuiApplication::primaryScreen()) {
        connect(screen, &QScreen::geometryChanged, this, &MoyuInputMethod::syncScreenGeometry);
        connect(screen, &QScreen::orientationChanged, this, &MoyuInputMethod::syncScreenGeometry);
    }
    connect(m_view.data(), &QWindow::widthChanged, this, [this](int) {
        if (m_active && m_keyboardHeight > 0) applyInputRegion(m_keyboardHeight);
    });
    connect(m_view.data(), &QWindow::heightChanged, this, [this](int) {
        if (m_active && m_keyboardHeight > 0) applyInputRegion(m_keyboardHeight);
    });
}

MoyuInputMethod::~MoyuInputMethod()
{
    if (m_view) {
        m_view->hide();
    }
}

void MoyuInputMethod::syncScreenGeometry()
{
    QScreen *screen = QGuiApplication::primaryScreen();
    if (!screen) {
        return;
    }
    const QSize size = screen->geometry().size();
    if (size.width() > 0 && size.height() > 0) {
        if (m_screenWidth != size.width() || m_screenHeight != size.height()) {
            m_screenWidth = size.width();
            m_screenHeight = size.height();
            emit screenGeometryChanged();
            if (m_active && m_keyboardHeight > 0) {
                applyInputRegion(m_keyboardHeight);
            }
        }
    }
}

int MoyuInputMethod::screenWidth() const
{
    return m_screenWidth;
}

int MoyuInputMethod::screenHeight() const
{
    return m_screenHeight;
}

bool MoyuInputMethod::isLandscape() const
{
    return m_screenWidth > m_screenHeight;
}

void MoyuInputMethod::syncHostState()
{
    bool valid = false;
    QString text;
    int cursor = 0;
    if (inputMethodHost()->surroundingText(text, cursor)) {
        if (m_surroundingText != text || m_cursorPosition != cursor) {
            m_surroundingText = text;
            m_cursorPosition = cursor;
            emit surroundingTextChanged();
        }
    }

    const int ct = inputMethodHost()->contentType(valid);
    const bool ht = inputMethodHost()->hiddenText(valid);
    const bool pe = inputMethodHost()->predictionEnabled(valid);
    if (m_contentType != ct || m_hiddenText != ht || m_predictionEnabled != pe) {
        m_contentType = ct;
        m_hiddenText = ht;
        m_predictionEnabled = pe;
        emit inputHintsChanged();
    }
}

void MoyuInputMethod::applyInputRegion(int height)
{
    if (!m_view) {
        return;
    }
    const int vw = m_view->width() > 0 ? m_view->width() : m_screenWidth;
    const int vh = m_view->height() > 0 ? m_view->height() : m_screenHeight;
    const int clampedHeight = qBound(0, height, vh);
    m_keyboardHeight = clampedHeight;
    if (!m_active || clampedHeight <= 0) {
        const QRegion empty;
        m_view->setMask(empty);
        inputMethodHost()->setScreenRegion(empty);
        inputMethodHost()->setInputMethodArea(empty);
        return;
    }
    const QRect kbRect(0, vh - clampedHeight, vw, clampedHeight);
    const QRegion region(kbRect);
    qWarning() << "[ubports-moyu] applyInputRegion screen:" << m_screenWidth << m_screenHeight
               << "view:" << m_view->geometry() << "dpr:" << m_view->devicePixelRatio()
               << "kbRect:" << kbRect;
    m_view->setMask(region);
    inputMethodHost()->setScreenRegion(region);
    inputMethodHost()->setInputMethodArea(region);
}

void MoyuInputMethod::show()
{
    syncScreenGeometry();
    syncHostState();
    m_active = true;
    emit activeChanged();
    if (m_keyboardHeight <= 0) {
        m_keyboardHeight = qRound(m_screenHeight * (isLandscape() ? 0.45 : 0.34));
    }
    applyInputRegion(m_keyboardHeight);
    m_view->show();
}

void MoyuInputMethod::hide()
{
    m_active = false;
    emit activeChanged();
    emit resetRequested();
    if (m_view) {
        m_view->hide();
    }
    const QRegion empty;
    inputMethodHost()->setScreenRegion(empty);
    inputMethodHost()->setInputMethodArea(empty);
}

void MoyuInputMethod::setPreedit(const QString &, int)
{
}

void MoyuInputMethod::switchContext(Maliit::SwitchDirection, bool)
{
}

QList<MAbstractInputMethod::MInputMethodSubView> MoyuInputMethod::subViews(Maliit::HandlerState) const
{
    QList<MInputMethodSubView> list;
    MInputMethodSubView sv;
    sv.subViewId = QStringLiteral("moyu");
    sv.subViewTitle = QStringLiteral("墨羽输入法");
    list.append(sv);
    return list;
}

void MoyuInputMethod::setActiveSubView(const QString &subViewId, Maliit::HandlerState)
{
    if (!subViewId.isEmpty()) {
        m_activeSubView = subViewId;
    }
}

QString MoyuInputMethod::activeSubView(Maliit::HandlerState) const
{
    return m_activeSubView;
}

void MoyuInputMethod::handleFocusChange(bool focusIn)
{
    if (focusIn) {
        syncHostState();
    } else {
        emit resetRequested();
    }
}

void MoyuInputMethod::handleAppOrientationChanged(int)
{
    syncScreenGeometry();
}

void MoyuInputMethod::update()
{
    syncHostState();
}

void MoyuInputMethod::reset()
{
    emit resetRequested();
}

void MoyuInputMethod::commit(const QString &text)
{
    inputMethodHost()->sendCommitString(text);
}

void MoyuInputMethod::sendPreedit(const QString &text)
{
    QList<Maliit::PreeditTextFormat> formats;
    if (!text.isEmpty()) {
        formats.append(Maliit::PreeditTextFormat(0, text.length(), Maliit::PreeditDefault));
    }
    inputMethodHost()->sendPreeditString(text, formats);
}

void MoyuInputMethod::sendKeyEvent(int qtKey, const QString &text, int modifiers)
{
    const Qt::KeyboardModifiers mods = static_cast<Qt::KeyboardModifiers>(modifiers);
    QKeyEvent press(QEvent::KeyPress, qtKey, mods, text);
    QKeyEvent release(QEvent::KeyRelease, qtKey, mods, text);
    inputMethodHost()->sendKeyEvent(press);
    inputMethodHost()->sendKeyEvent(release);
}

void MoyuInputMethod::requestHide()
{
    inputMethodHost()->notifyImInitiatedHiding();
    hide();
}

void MoyuInputMethod::updateKeyboardHeight(int height)
{
    if (m_active) {
        applyInputRegion(height);
    } else {
        m_keyboardHeight = height;
    }
}

void MoyuInputMethod::switchToSystemKeyboard()
{
    const QString confPath = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
                             + QStringLiteral("/maliit.org/server.conf");
    QSettings settings(confPath, QSettings::IniFormat);
    settings.beginGroup(QStringLiteral("maliit"));
    settings.setValue(QStringLiteral("onscreen/enabled"),
                      QStringLiteral("liblomiri-keyboard-plugin.so:en"));
    settings.setValue(QStringLiteral("onscreen/active"),
                      QStringLiteral("liblomiri-keyboard-plugin.so:en"));
    settings.endGroup();
    settings.sync();
    const QString dropIn = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
                           + QStringLiteral("/systemd/user/maliit-server.service.d/ubports-moyu.conf");
    QFile::remove(dropIn);
    QProcess::startDetached(QStringLiteral("/bin/sh"),
                            QStringList() << QStringLiteral("-c")
                                          << QStringLiteral("systemctl --user daemon-reload && systemctl --user restart maliit-server.service"));
}
