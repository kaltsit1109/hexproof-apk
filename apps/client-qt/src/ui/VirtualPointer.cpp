// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Hexproof contributors

#include "VirtualPointer.h"

#include <QCoreApplication>
#include <QMouseEvent>
#include <QQuickWindow>
#include <qpa/qwindowsysteminterface.h>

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
    // Go through the platform window-system queue, the same path Qt Quick Test
    // uses to synthesize input. Posting a QMouseEvent straight at the window
    // was accepted by the queue but never reached the delivery agent.
    QWindowSystemInterface::handleMouseEvent(window, position,
                                             window->mapToGlobal(position),
                                             buttons, button, type);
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
