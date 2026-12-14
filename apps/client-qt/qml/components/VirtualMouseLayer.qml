// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Hexproof contributors

pragma Translator: "Table"

import QtQuick
import QtQuick.Window
import Hexproof.Input 1.0

// A cursor the finger drives, with explicit click buttons.
//
// Touch has no pointer and no secondary button. Here the finger moves a cursor
// instead of acting directly, and every action is an injected mouse event:
//
//   drag on the pad      move the cursor
//   tap on the pad       left click where you tapped
//   hold on the pad      right click (opens the card menu)
//   左键 / 右键 buttons   click at the cursor without moving it
//
// The events are posted, not sent, so they arrive on the next loop turn and
// are hit-tested normally instead of being dropped inside a pointer handler.
Item {
    id: root

    required property var tableController
    property bool active: false
    visible: active
    z: 2700

    readonly property real gain: 1.6
    property point cursor: Qt.point(width * 0.5, height * 0.5)
    // Visible so a build that does not deliver injected events is obvious.
    property int clickCount: 0
    // The left button is a toggle: pressing it holds the real left button
    // down, so dragging the pad afterwards drags the card under the cursor.
    property bool leftHeld: false

    // Guards against the injected click landing on one of these buttons and
    // firing another click: that recursed until the process died.
    property bool injecting: false

    signal exitRequested()

    // Resolved through the attached Window object: the bare `window`
    // identifier is not visible inside these functions, which is what made
    // every injection throw and left the pad disabled.
    readonly property var hostWindow: Window.window

    Component.onCompleted: {
        const origin = root.mapToItem(null, 0, 0)
        console.log("VirtualMouse layer geometry", origin.x, origin.y,
                    root.width, root.height,
                    "window", hostWindow ? hostWindow.width : -1,
                    hostWindow ? hostWindow.height : -1)
    }

    // A hairline frame around the screen while the mode is on: if the frame is
    // missing, the layer is not actually covering the table, and every tap
    // still reaches the cards directly.
    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.width: Theme.size(2)
        border.color: "#FFD24D"
        opacity: 0.5
        z: 3
    }

    function place(x, y) {
        const nx = Math.max(1, Math.min(width - 1, x))
        const ny = Math.max(1, Math.min(height - 1, y))
        cursor = Qt.point(nx, ny)
        if (hostWindow) {
            // Scene coordinates: the layer may sit inside a page that is not
            // at the window origin.
            const p = root.mapToItem(null, nx, ny)
            VirtualPointer.hover(hostWindow, p.x, p.y)
        }
    }

    function click(button) {
        if (injecting)
            return
        clickCount += 1
        console.log("VirtualMouse: click", button, "at", cursor.x, cursor.y)
        if (!hostWindow) {
            console.log("VirtualMouse: no window, click dropped")
            return
        }
        // Disable the whole overlay for the turn the queued event is
        // delivered. Disabling only the pad was not enough: the event could
        // land on one of these buttons and start the click again.
        injecting = true
        root.enabled = false
        try {
            const p = root.mapToItem(null, cursor.x, cursor.y)
            VirtualPointer.click(hostWindow, p.x, p.y, button)
        } finally {
            restoreTimer.restart()
        }
    }

    // Toggle the real left button. While held, moving the pad is a drag: the
    // injected moves carry the left button state and Qt routes them to the
    // grabber, which is the card that received the press.
    function toggleLeftHold() {
        if (injecting)
            return
        if (!hostWindow) {
            root.enabled = true
            return
        }
        if (leftHeld) {
            leftHeld = false
            injecting = true
            root.enabled = false
            try {
                const p = root.mapToItem(null, cursor.x, cursor.y)
                VirtualPointer.release(hostWindow, p.x, p.y, Qt.LeftButton)
            } finally {
                restoreTimer.restart()
            }
            return
        }
        injecting = true
        root.enabled = false
        try {
            const p = root.mapToItem(null, cursor.x, cursor.y)
            VirtualPointer.press(hostWindow, p.x, p.y, Qt.LeftButton)
        } finally {
            restoreTimer.restart()
        }
        leftHeld = true
    }

    Timer {
        id: restoreTimer
        interval: 90
        onTriggered: {
            root.enabled = true
            pad.enabled = true
            injecting = false
        }
    }

    onActiveChanged: {
        // Recover from any earlier failure that left the overlay disabled.
        restoreTimer.stop()
        root.enabled = true
        pad.enabled = true
        injecting = false
        if (active) {
            cursor = Qt.point(width * 0.5, height * 0.5)
            clickCount = 0
            leftHeld = false
            Qt.callLater(() => root.place(root.cursor.x, root.cursor.y))
        } else if (leftHeld) {
            // Leaving the mode must not leave a button logically pressed.
            leftHeld = false
            const p = root.mapToItem(null, cursor.x, cursor.y)
            VirtualPointer.release(hostWindow, p.x, p.y, Qt.LeftButton)
        }
    }

    // The pad: dragging moves the cursor and nothing else. Every click comes
    // from the buttons, so a touch never acts on the table directly.
    MouseArea {
        id: pad
        anchors.fill: parent
        preventStealing: true

        property point last
        property point pressPoint
        property double pressStamp
        property real travel

        onPressed: function(mouse) {
            last = Qt.point(mouse.x, mouse.y)
            pressStamp = Date.now()
            travel = 0
        }
        onPositionChanged: function(mouse) {
            const dx = mouse.x - last.x
            const dy = mouse.y - last.y
            last = Qt.point(mouse.x, mouse.y)
            travel += Math.hypot(dx, dy)
            root.place(root.cursor.x + dx * root.gain,
                       root.cursor.y + dy * root.gain)
        }
        onReleased: {
            // Touching the pad only moves the cursor. Clicks come from the
            // on-screen buttons, so a touch never acts on the table directly.
            root.place(root.cursor.x, root.cursor.y)
        }
    }

    // The cursor itself: a ring so the exact point stays visible.
    Item {
        x: root.cursor.x - width / 2
        y: root.cursor.y - height / 2
        width: Theme.size(26)
        height: width
        z: 1
        opacity: 0.85

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            border.width: Theme.size(2)
            border.color: "#FFD24D"
        }
        Rectangle {
            anchors.centerIn: parent
            width: Theme.size(4)
            height: width
            radius: width / 2
            color: "#FFD24D"
        }
    }

    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Theme.size(14)
        spacing: Theme.size(10)
        z: 2

        Rectangle {
            objectName: "virtualClickButton"
            width: Theme.size(64)
            height: Theme.size(48)
            radius: Theme.size(8)
            color: clickArea.pressed
                   ? Theme.primary
                   : Theme.withAlpha(Theme.surfaceElevated, 0.92)
            border.width: 1
            border.color: Theme.border

            Text {
                anchors.centerIn: parent
                text: qsTranslate("Table", "点击")
                color: Theme.text
                font.pixelSize: Theme.fontSize(12)
            }
            MouseArea {
                id: clickArea
                anchors.fill: parent
                onClicked: root.click(Qt.LeftButton)
            }
        }

        Rectangle {
            objectName: "virtualLeftButton"
            width: Theme.size(64)
            height: Theme.size(48)
            radius: Theme.size(8)
            color: root.leftHeld
                   ? "#FFD24D"
                   : (leftArea.pressed
                      ? Theme.primary
                      : Theme.withAlpha(Theme.surfaceElevated, 0.92))
            border.width: 1
            border.color: Theme.border

            Text {
                anchors.centerIn: parent
                text: root.leftHeld
                      ? qsTranslate("Table", "松开")
                      : qsTranslate("Table", "拖拽")
                color: root.leftHeld ? "#1A1A1A" : Theme.text
                font.pixelSize: Theme.fontSize(12)
            }
            MouseArea {
                id: leftArea
                anchors.fill: parent
                // Toggle: press-and-hold the real button so the pad can drag.
                onClicked: root.toggleLeftHold()
            }
        }

        Rectangle {
            objectName: "virtualRightButton"
            width: Theme.size(64)
            height: Theme.size(48)
            radius: Theme.size(8)
            color: rightArea.pressed
                   ? Theme.primary
                   : Theme.withAlpha(Theme.surfaceElevated, 0.92)
            border.width: 1
            border.color: Theme.border

            Text {
                anchors.centerIn: parent
                text: qsTranslate("Table", "右键")
                color: Theme.text
                font.pixelSize: Theme.fontSize(12)
            }
            MouseArea {
                id: rightArea
                anchors.fill: parent
                onClicked: root.click(Qt.RightButton)
            }
        }
    }

    Row {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: Theme.size(12)
        spacing: Theme.size(10)
        z: 2

        Rectangle {
            height: Theme.size(24)
            width: hintText.width + Theme.size(16)
            radius: Theme.size(6)
            color: Theme.withAlpha(Theme.surfaceElevated, 0.85)

            Text {
                id: hintText
                anchors.centerIn: parent
                text: qsTranslate("Table", "虚拟鼠标 · 已点击 %1 次").arg(root.clickCount)
                color: Theme.textSecondary
                font.pixelSize: Theme.fontSize(10)
            }
        }
        Rectangle {
            width: Theme.size(22)
            height: Theme.size(22)
            radius: width / 2
            color: Theme.withAlpha(Theme.surfaceElevated, 0.92)
            border.width: 1
            border.color: Theme.border

            Text {
                anchors.centerIn: parent
                text: "×"
                color: Theme.text
                font.pixelSize: Theme.fontSize(12)
            }
            MouseArea {
                anchors.fill: parent
                onClicked: root.exitRequested()
            }
        }
    }
}
