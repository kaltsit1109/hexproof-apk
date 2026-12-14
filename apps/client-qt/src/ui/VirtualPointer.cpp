// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Hexproof contributors

#include "VirtualPointer.h"

#include <QCoreApplication>
#include <QMouseEvent>
#include <QQuickWindow>

VirtualPointer::VirtualPointer(QObject *parent)
    : QObject(parent)
{
}

void VirtualPointer::send(QQuickWindow *window, QEvent::Type type,
                          const QPointF &position, Qt::MouseButton button,
                          Qt::MouseButtons buttons)
{
    if (!window)
        return;
    // Post, do not send: this is called from inside a QML pointer handler, and
    // re-entering the delivery agent from there drops the event. Posting lets
    // it arrive on the next loop turn like a real one.
    auto *event = new QMouseEvent(type, position, window->mapToGlobal(position),
                                  button, buttons, Qt::NoModifier);
    QCoreApplication::postEvent(window, event);
}

void VirtualPointer::hover(QQuickWindow *window, qreal x, qreal y)
{
    // The held-button state rides along, so a move during a press is a drag.
    send(window, QEvent::MouseMove, QPointF(x, y), Qt::NoButton, m_buttons);
}

void VirtualPointer::press(QQuickWindow *window, qreal x, qreal y, int button)
{
    const auto pressed = Qt::MouseButton(button);
    m_buttons |= pressed;
    send(window, QEvent::MouseButtonPress, QPointF(x, y), pressed, m_buttons);
}

void VirtualPointer::release(QQuickWindow *window, qreal x, qreal y, int button)
{
    const auto released = Qt::MouseButton(button);
    m_buttons &= ~Qt::MouseButtons(released);
    send(window, QEvent::MouseButtonRelease, QPointF(x, y), released, m_buttons);
}

void VirtualPointer::click(QQuickWindow *window, qreal x, qreal y, int button)
{
    // Two posted events, in order: the queue keeps the press ahead of the
    // release, so the target sees a complete click.
    press(window, x, y, button);
    release(window, x, y, button);
}
