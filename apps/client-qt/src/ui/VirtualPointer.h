// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Hexproof contributors

#pragma once

#include <QEvent>
#include <QObject>
#include <QPointF>
#include <QPointer>

class QQuickWindow;

/// Synthetic mouse events for the touch "virtual mouse" mode.
///
/// Android has no cursor and no secondary button. The QML layer draws a cursor
/// and calls these methods; the injected events reach the ordinary Qt Quick
/// pointer handling, so hover previews, right-click menus and drag-and-drop all
/// behave exactly as they do with a real mouse.
class VirtualPointer : public QObject
{
    Q_OBJECT

public:
    explicit VirtualPointer(QObject *parent = nullptr);

    /// Move the cursor. While a button is held this is a drag, because the
    /// injected move carries the held button state.
    Q_INVOKABLE void hover(QQuickWindow *window, qreal x, qreal y);
    Q_INVOKABLE void press(QQuickWindow *window, qreal x, qreal y, int button);
    Q_INVOKABLE void release(QQuickWindow *window, qreal x, qreal y, int button);
    Q_INVOKABLE void click(QQuickWindow *window, qreal x, qreal y, int button);

protected:
    bool eventFilter(QObject *watched, QEvent *event) override;

private:
    void send(QQuickWindow *window, QEvent::Type type, const QPointF &position,
              Qt::MouseButton button, Qt::MouseButtons buttons);

    Qt::MouseButtons m_buttons = Qt::NoButton;
    QPointer<QQuickWindow> m_watched;
    // Set right before an injection so the filter can prove whether the event
    // ever arrives at the window.
    QEvent::Type m_pendingType = QEvent::None;
    QPointF m_pendingPosition;
};

