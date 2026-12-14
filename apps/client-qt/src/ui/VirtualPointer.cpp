// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Hexproof contributors

#include "VirtualPointer.h"

#include <QCoreApplication>
#include <QDebug>
#include <QMouseEvent>
#include <QQuickWindow>
#include <qpa/qwindowsysteminterface.h>

VirtualPointer::VirtualPointer(QObject *parent)
    : QObject(parent)
{
    qInfo() << "VirtualPointer: created";
}

bool VirtualPointer::eventFilter(QObject *watched, QEvent *event)
{
    if (event->type() == QEvent::MouseButtonPress
            || event->type() == QEvent::MouseButtonRelease) {
        auto *mouse = static_cast<QMouseEvent *>(event);
        const bool injected = m_pendingType != QEvent::None
                              && event->type() == m_pendingType
                              && (mouse->position() - m_pendingPosition)
                                     .manhattanLength() < 3;
        if (injected) {
            m_pendingType = QEvent::None;
            qInfo() << "VirtualPointer: delivered" << event->type()
                    << "at" << mouse->position()
                    << "accepted" << mouse->isAccepted();
        }
    }
    return QObject::eventFilter(watched, event);
}

void VirtualPointer::send(QQuickWindow *window, QEvent::Type type,
                          const QPointF &position, Qt::MouseButton button,
                          Qt::MouseButtons buttons)
{
    if (!window) {
        qWarning() << "VirtualPointer: no window, event dropped" << type;
        return;
    }
    if (m_watched != window) {
        if (m_watched)
            m_watched->removeEventFilter(this);
        window->installEventFilter(this);
        m_watched = window;
    }
    if (type == QEvent::MouseButtonPress || type == QEvent::MouseButtonRelease) {
        m_pendingType = type;
        m_pendingPosition = position;
    }
    // The platform interface takes native (device) pixels, while QML works in
    // device-independent pixels. Without this the pointer landed at 1/DPR of
    // the intended place, which is why the rail highlight drifted.
    const qreal dpr = window->devicePixelRatio();
    const QPointF localNative = position * dpr;
    const QPointF globalNative =
        QPointF(window->mapToGlobal(position)) * dpr;
    const bool queued = QWindowSystemInterface::handleMouseEvent(
        window, localNative, globalNative, buttons, button, type);
    qInfo() << "VirtualPointer: inject" << type << "qml" << position
            << "native" << localNative << "dpr" << dpr << "queued" << queued;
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
    // Two queued events, in order: the queue keeps the press ahead of the
    // release, so the target sees a complete click.
    press(window, x, y, button);
    release(window, x, y, button);
}
