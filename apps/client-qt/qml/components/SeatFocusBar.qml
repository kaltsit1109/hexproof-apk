// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Hexproof contributors

pragma ComponentBehavior: Bound
pragma Translator: "Table"

import QtQuick
import QtQuick.Layouts

// The seat strip for a multiplayer pod.
//
// The focused layout shows one battlefield at full size and folds the rest
// away, so this bar is how you reach the others: one chip per seat, plus a
// "总览" chip that returns to the 2x2 grid.
Rectangle {
    id: root

    required property var tableController

    implicitHeight: Theme.size(36)
    color: Theme.withAlpha(Theme.surfaceMuted, 0.94)

    Rectangle {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: 1
        color: Theme.tableDivider
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.size(6)
        anchors.rightMargin: Theme.size(6)
        spacing: Theme.size(6)

        Repeater {
            model: [{ "seat": -1, "label": qsTranslate("Table", "总览") }]
                    .concat(root.tableController.battlefieldSeats.map(function(seat) {
                        return {
                            "seat": seat.seat,
                            "label": root.tableController.sharedZones.displayNameForSeat(seat.seat)
                        }
                    }))

            delegate: Rectangle {
                id: chip
                required property var modelData

                readonly property bool focused:
                    chip.modelData.seat < 0
                    ? !root.tableController.edhFocusLayout
                    : (root.tableController.edhFocusLayout
                       && root.tableController.battlefieldLayout.effectiveFocusSeat()
                          === chip.modelData.seat)

                Layout.preferredHeight: Theme.size(28)
                Layout.preferredWidth: label.width + Theme.size(20)
                Layout.alignment: Qt.AlignVCenter
                radius: Theme.radiusSmall
                color: chip.focused
                       ? Theme.primary
                       : Theme.withAlpha(Theme.surfaceElevated, 0.9)
                border.width: 1
                border.color: chip.focused ? Theme.primary : Theme.border

                Text {
                    id: label
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: chip.modelData.label
                    color: chip.focused ? "#FFFFFF" : Theme.text
                    font.pixelSize: Theme.fontSize(11)
                    elide: Text.ElideRight
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        if (chip.modelData.seat < 0)
                            root.tableController.edhBattlefieldLayout = "grid"
                        else
                            root.tableController.battlefieldLayout.focusSeat(
                                chip.modelData.seat)
                    }
                }
            }
        }

        Item { Layout.fillWidth: true }
    }
}
