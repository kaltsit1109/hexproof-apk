// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Hexproof contributors

pragma Translator: "Table"

import QtQuick
import Hexproof.Input 1.0

// A cursor the finger drives, with explicit buttons.
//
// Touch has no pointer and no secondary button, which makes the desktop-shaped
// table awkward on a phone: hovering a card never happens, and a drag is the
// only way to reach a precise target. Here the finger moves a cursor instead
// (drag anywhere on the pad), and two on-screen buttons press the real mouse
// buttons at the cursor position. Holding the left button while moving the pad
// is an ordinary drag-and-drop.
Item {
    id: root

    required property var tableController
    property bool active: false
    visible: active
    z: 2700

    // A little gain shortens the travel needed to cross the screen without
    // making small adjustments jumpy.
    readonly property real gain: 1.6
    property point cursor: Qt.point(width * 0.5, height * 0.5)
    property bool leftHeld: false

    signal exitRequested()

    function place(x, y) {
        const nx = Math.max(1, Math.min(width - 1, x))
        const ny = Math.max(1, Math.min(height - 1, y))
        cursor = Qt.point(nx, ny)
        VirtualPointer.hover(window, nx, ny)
    }

    onActiveChanged: {
        if (active) {
            cursor = Qt.point(width * 0.5, height * 0.5)
            Qt.callLater(() => root.place(root.cursor.x, root.cursor.y))
        } else if (leftHeld) {
            leftHeld = false
            VirtualPointer.release(window, cursor.x, cursor.y, Qt.LeftButton)
        }
    }

    // The pad: dragging anywhere moves the cursor.
    MouseArea {
        anchors.fill: parent
        preventStealing: true
        hoverEnabled: false

        property point last

        onPressed: function(mouse) {
            last = Qt.point(mouse.x, mouse.y)
        }
        onPositionChanged: function(mouse) {
            const dx = mouse.x - last.x
            const dy = mouse.y - last.y
            last = Qt.point(mouse.x, mouse.y)
            root.place(root.cursor.x + dx * root.gain,
                       root.cursor.y + dy * root.gain)
        }
        onReleased: root.place(root.cursor.x, root.cursor.y)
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

        // Pressing and holding is a real button press: move the pad while held
        // and the card drags.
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
                onPressed: {
                    root.leftHeld = true
                    VirtualPointer.press(window, root.cursor.x,
                                         root.cursor.y, Qt.LeftButton)
                }
                onReleased: {
                    root.leftHeld = false
                    VirtualPointer.release(window, root.cursor.x,
                                           root.cursor.y, Qt.LeftButton)
                }
                onCanceled: {
                    if (!root.leftHeld)
                        return
                    root.leftHeld = false
                    VirtualPointer.release(window, root.cursor.x,
                                           root.cursor.y, Qt.LeftButton)
                }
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
                onPressed: VirtualPointer.press(window, root.cursor.x,
                                                root.cursor.y, Qt.RightButton)
                onReleased: VirtualPointer.release(window, root.cursor.x,
                                                   root.cursor.y, Qt.RightButton)
                onCanceled: VirtualPointer.release(window, root.cursor.x,
                                                   root.cursor.y, Qt.RightButton)
            }
        }
    }

    Row {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: Theme.size(12)
        spacing: Theme.size(10)
        z: 2

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: qsTranslate("Table", "虚拟鼠标：拖动屏幕移动光标")
            color: Theme.textSecondary
            font.pixelSize: Theme.fontSize(10)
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
