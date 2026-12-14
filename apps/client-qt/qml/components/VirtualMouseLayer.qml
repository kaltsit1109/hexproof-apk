// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Hexproof contributors

pragma Translator: "Table"

import QtQuick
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
    property bool holdFired: false

    signal exitRequested()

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
        VirtualPointer.hover(window, nx, ny)
    }

    function click(button) {
        clickCount += 1
        // The pad covers the whole screen, so an injected click would hit the
        // pad itself instead of the card underneath. Disable it for the turn
        // the queued event is delivered, then restore.
        pad.enabled = false
        VirtualPointer.click(window, cursor.x, cursor.y, button)
        restoreTimer.restart()
    }

    Timer {
        id: restoreTimer
        interval: 90
        onTriggered: pad.enabled = true
    }

    onActiveChanged: {
        if (active) {
            cursor = Qt.point(width * 0.5, height * 0.5)
            clickCount = 0
            Qt.callLater(() => root.place(root.cursor.x, root.cursor.y))
        }
    }

    Timer {
        id: padHold
        interval: 450
        onTriggered: {
            root.holdFired = true
            root.click(Qt.RightButton)
        }
    }

    // The pad: drag moves the cursor, a tap clicks, a hold right-clicks.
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
            pressPoint = last
            pressStamp = Date.now()
            travel = 0
            root.holdFired = false
            padHold.restart()
        }
        onPositionChanged: function(mouse) {
            const dx = mouse.x - last.x
            const dy = mouse.y - last.y
            last = Qt.point(mouse.x, mouse.y)
            travel += Math.hypot(dx, dy)
            if (travel > Theme.size(10))
                padHold.stop()
            root.place(root.cursor.x + dx * root.gain,
                       root.cursor.y + dy * root.gain)
        }
        onReleased: {
            padHold.stop()
            if (root.holdFired) {
                root.holdFired = false
                return
            }
            // A short, still press is a left click at that point.
            if (travel < Theme.size(10) && Date.now() - pressStamp < 450)
                root.click(Qt.LeftButton)
        }
        onCanceled: padHold.stop()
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
            objectName: "virtualLeftButton"
            width: Theme.size(64)
            height: Theme.size(48)
            radius: Theme.size(8)
            color: leftArea.pressed
                   ? Theme.primary
                   : Theme.withAlpha(Theme.surfaceElevated, 0.92)
            border.width: 1
            border.color: Theme.border

            Text {
                anchors.centerIn: parent
                text: qsTranslate("Table", "左键")
                color: Theme.text
                font.pixelSize: Theme.fontSize(12)
            }
            MouseArea {
                id: leftArea
                anchors.fill: parent
                onClicked: root.click(Qt.LeftButton)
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
