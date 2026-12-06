// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Hexproof contributors
import QtQuick

// Context click for every platform: a right click where one exists, and a
// press-and-hold where the device only has touch.
//
// The call sites keep the exact gate they had before (`enabled:`) and only
// switch from `onTapped:` to `onContextRequested:`. Desktop behaviour is
// unchanged: the handler still accepts only the right button and the long
// press path stays disabled, so a held left click can never open a menu
// there.
TapHandler {
    id: root

    // How long the finger has to rest before the menu opens. Android's own
    // press-and-hold interval is 500 ms; a slightly shorter value makes a
    // context menu feel like a secondary click instead of a "did I hold it
    // long enough?" wait, without firing during a pause before a drag.
    property real holdThreshold: 0.45

    readonly property bool touchContext: Qt.platform.os === "android"
                                         || Qt.platform.os === "ios"

    // Mirrors QEventPoint for a real click and QQuickHandlerPoint for a hold,
    // so call sites keep using `point.position.x/y` either way.
    signal contextRequested(var point)

    acceptedButtons: root.touchContext
                     ? (Qt.LeftButton | Qt.RightButton)
                     : Qt.RightButton
    longPressThreshold: root.holdThreshold

    onTapped: function(point, button) {
        if (button === Qt.RightButton)
            root.contextRequested(point)
    }

    onLongPressed: {
        if (root.touchContext)
            root.contextRequested(root.point)
    }
}
