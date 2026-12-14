// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2026 Hexproof contributors

pragma ComponentBehavior: Bound
pragma Translator: "Table"

import QtQuick
import QtQuick.Layouts
import Qt.labs.settings 1.1

Item {
    id: root

    required property var tableController

    // Touch screens are narrow, so the action rail and the hand tray can be
    // folded away to give the battlefield the full width. Two small floating
    // tabs always sit on the edges to bring them back.
    readonly property bool touchViewport:
        Qt.platform.os === "android" || Qt.platform.os === "ios"
    property bool railCollapsed: false
    property bool handCollapsed: false
    property bool zonesCollapsed: false

    // Remembered across launches: the virtual cursor is a mode, not a gesture.
    Settings {
        id: tableUiSettings
        property bool virtualMouse: false
    }

    property alias battlefieldView: battlefieldView
    property alias chatInput: gameLogRail.chatInput

    property alias librarySearchPopup: editorPopups.librarySearchPopup
    property alias shuffleLibraryReminder: editorPopups.shuffleLibraryReminder
    property alias publicZoneBrowser: editorPopups.publicZoneBrowser
    property alias lifeEditor: editorPopups.lifeEditor
    property alias drawCardsEditor: editorPopups.drawCardsEditor
    property alias libraryTopCountEditor: editorPopups.libraryTopCountEditor
    property alias libraryMoveCardsEditor: editorPopups.libraryMoveCardsEditor
    property alias counterLabelEditor: editorPopups.counterLabelEditor
    property alias playerCounterValueEditor: editorPopups.playerCounterValueEditor
    property alias cardCounterEditor: editorPopups.cardCounterEditor
    property alias cardFacePicker: editorPopups.cardFacePicker
    property alias libraryPositionEditor: editorPopups.libraryPositionEditor
    property alias handLibraryPositionEditor: editorPopups.handLibraryPositionEditor
    property alias tokenPicker: editorPopups.tokenPicker
    property alias emblemBrowser: editorPopups.emblemBrowser
    property alias commanderDamagePopup: editorPopups.commanderDamagePopup

    property alias diceRollPopup: tableDialogs.diceRollPopup
    property alias leaveRoomConfirmation: tableDialogs.leaveRoomConfirmation
    property alias libraryAccessConfirmation: tableDialogs.libraryAccessConfirmation
    property alias publicZoneMoveConfirmation: tableDialogs.publicZoneMoveConfirmation
    property alias concedeConfirmation: tableDialogs.concedeConfirmation
    property alias shuffleConfirmation: tableDialogs.shuffleConfirmation
    property alias mulliganConfirmation: tableDialogs.mulliganConfirmation
    property alias discardHandConfirmation:
        tableDialogs.discardHandConfirmation
    property alias drawConfirmation: tableDialogs.drawConfirmation
    property alias restartConfirmation: tableDialogs.restartConfirmation
    property alias rulesWarningDialog: tableDialogs.rulesWarningDialog
    property alias combatDeclarationPopup:
        tableDialogs.combatDeclarationPopup
    property alias gameResultPopup: tableDialogs.gameResultPopup
    property alias landPlayPopup: tableDialogs.landPlayPopup

    property alias ownLibraryMenu: tableMenus.ownLibraryMenu
    property alias opponentLibraryMenu: tableMenus.opponentLibraryMenu
    property alias battlefieldAreaMenu: tableMenus.battlefieldAreaMenu
    property alias handAreaMenu: tableMenus.handAreaMenu
    property alias handCardMenu: tableMenus.handCardMenu
    property alias cardToolsMenu: tableMenus.cardToolsMenu
    property alias tableSettingsPopup: settingsPopupItem
    property alias shortcutHelp: shortcutHelpItem

    function requestPaint() {
        relationLayer.requestPaint()
    }

    function closeGameInteractions() {
        for (const popup of modalPopups)
            popup.close()
        for (const menu of [ownLibraryMenu, opponentLibraryMenu,
                            battlefieldAreaMenu, handAreaMenu, handCardMenu,
                            cardToolsMenu]) {
            menu.close()
        }
    }

    readonly property var modalPopups: [
        librarySearchPopup,
        shuffleLibraryReminder,
        publicZoneBrowser,
        lifeEditor,
        drawCardsEditor,
        libraryTopCountEditor,
        libraryMoveCardsEditor,
        counterLabelEditor,
        playerCounterValueEditor,
        cardCounterEditor,
        cardFacePicker,
        diceRollPopup,
        libraryPositionEditor,
        handLibraryPositionEditor,
        tokenPicker,
        emblemBrowser,
        commanderDamagePopup,
        leaveRoomConfirmation,
        concedeConfirmation,
        shuffleConfirmation,
        mulliganConfirmation,
        discardHandConfirmation,
        drawConfirmation,
        restartConfirmation,
        rulesWarningDialog,
        combatDeclarationPopup,
        libraryAccessConfirmation,
        publicZoneMoveConfirmation,
        settingsPopupItem,
        tableBackgroundPopup,
        gameResultPopup,
        landPlayPopup,
        shortcutHelpItem
    ]
    readonly property bool modalOpen: modalPopups.some(popup => popup.opened)

    anchors.fill: parent

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            TableActionRail {
                tableController: root.tableController
                leaveRoomConfirmation: root.leaveRoomConfirmation
                visible: !root.railCollapsed
            }

            SharedZonesView {
                objectName: "sharedZonesView"
                Layout.minimumWidth: root.tableController.sharedZoneRailWidth
                Layout.preferredWidth: root.tableController.sharedZoneRailWidth
                Layout.maximumWidth: root.tableController.sharedZoneRailWidth
                Layout.fillHeight: true
                visible: root.tableController.showSharedColumn
                tableController: root.tableController
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                SeatFocusBar {
                    objectName: "seatFocusBar"
                    Layout.fillWidth: true
                    visible: root.tableController.usesEDHBattlefieldLayout
                    tableController: root.tableController
                }

                BattlefieldView {
                    id: battlefieldView
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    tableController: root.tableController
                    areaMenu: root.battlefieldAreaMenu
                    cardMenu: root.cardToolsMenu
                    publicZoneBrowserPopup: root.publicZoneBrowser
                }

                TableHandArea {
                    tableController: root.tableController
                    handCollapsed: root.handCollapsed
                    zonesCollapsed: root.zonesCollapsed
                }
            }

            TableGameLogRail {
                id: gameLogRail
                tableController: root.tableController
            }
        }
    }

    TableRelationLayer {
        id: relationLayer
        anchors.fill: parent
        tableController: root.tableController
        arrows: root.tableController.tableArrows
        cardPoints: root.tableController.battlefieldCardPoints
        seatPoints: root.tableController.battlefieldSeatPoints
        localSeat: root.tableController.roomSession.seatIndex
    }

    TableAttachmentStackLayer {
        tableController: root.tableController
    }

    TableOpponentZonePanelLayer {
        objectName: "opponentZonePanelLayer"
        anchors.fill: parent
        z: 3000
        visible: !root.tableController.gameSession.sideboarding
        tableController: root.tableController
        publicZoneBrowserPopup: root.publicZoneBrowser
    }

    TableOverlayLayer {
        tableController: root.tableController
    }

    BattlefieldViewControls {
        tableController: root.tableController
        logRail: gameLogRail
    }

    VirtualMouseLayer {
        objectName: "virtualMouseLayer"
        anchors.fill: parent
        active: tableUiSettings.virtualMouse && root.touchViewport
        tableController: root.tableController
        onExitRequested: tableUiSettings.virtualMouse = false
    }

    // Floating fold tabs. They stay at the screen edges so a collapsed panel
    // is always one tap away, and they sit under the modal layer so a dialog
    // still covers them.
    Rectangle {
        objectName: "railCollapseTab"
        visible: root.touchViewport
        z: 2600
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.size(16)
        height: Theme.size(72)
        radius: Theme.size(7)
        color: Theme.withAlpha(Theme.surfaceElevated, 0.72)
        border.width: 1
        border.color: Theme.border

        Text {
            anchors.centerIn: parent
            text: root.railCollapsed ? "›" : "‹"
            color: Theme.text
            font.pixelSize: Theme.fontSize(14)
        }
        MouseArea {
            anchors.fill: parent
            onClicked: root.railCollapsed = !root.railCollapsed
        }
    }

    Rectangle {
        objectName: "handCollapseTab"
        visible: root.touchViewport
        z: 2600
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: -Theme.size(40)
        width: Theme.size(92)
        height: Theme.size(26)
        radius: Theme.size(7)
        color: Theme.withAlpha(Theme.surfaceElevated, 0.72)
        border.width: 1
        border.color: Theme.border

        Text {
            anchors.centerIn: parent
            text: root.handCollapsed ? "手牌 ▲" : "手牌 ▼"
            color: Theme.text
            font.pixelSize: Theme.fontSize(12)
        }
        MouseArea {
            anchors.fill: parent
            onClicked: root.handCollapsed = !root.handCollapsed
        }
    }

    Rectangle {
        objectName: "zonesCollapseTab"
        visible: root.touchViewport
        z: 2600
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: Theme.size(40)
        width: Theme.size(92)
        height: Theme.size(26)
        radius: Theme.size(7)
        color: Theme.withAlpha(Theme.surfaceElevated, 0.72)
        border.width: 1
        border.color: Theme.border

        Text {
            anchors.centerIn: parent
            text: root.zonesCollapsed ? "区域 ▲" : "区域 ▼"
            color: Theme.text
            font.pixelSize: Theme.fontSize(12)
        }
        MouseArea {
            anchors.fill: parent
            onClicked: root.zonesCollapsed = !root.zonesCollapsed
        }
    }

    TableEditorPopups {
        id: editorPopups
        tableController: root.tableController
    }

    TableDialogs {
        id: tableDialogs
        tableController: root.tableController
    }

    TableMenus {
        id: tableMenus
        anchors.fill: parent
        tableController: root.tableController
        drawCardsEditorPopup: root.drawCardsEditor
        publicZoneBrowserPopup: root.publicZoneBrowser
        libraryTopCountEditorPopup: root.libraryTopCountEditor
        tokenPickerPopup: root.tokenPicker
        handLibraryPositionEditorPopup: root.handLibraryPositionEditor
        cardCounterEditorPopup: root.cardCounterEditor
        libraryPositionEditorPopup: root.libraryPositionEditor
        discardHandConfirmation: root.discardHandConfirmation
    }

    TableSettingsPopup {
        id: settingsPopupItem
        objectName: "tableSettingsPopup"
        virtualMouseEnabled: tableUiSettings.virtualMouse
        onVirtualMouseToggled: function(enabled) {
            tableUiSettings.virtualMouse = enabled
        }
        onBackgroundRequested: tableBackgroundPopup.open()
        onAudioRequested: {
            const window = root.tableController.appWindow
            if (window && typeof window.pushScreen === "function")
                window.pushScreen("screens/AudioSettings.qml", root.tableController.preferencesModel
                                  ? {settings:root.tableController.preferencesModel} : {})
        }
        onSettingsRequested: function(showPlayers, showShared,
                                      showInspector, counterCount,
                                      showGameLog) {
            root.tableController.sessionUi.applyTableSettings(
                        showPlayers, showShared, showInspector,
                        counterCount, showGameLog)
        }
    }

    TableBackgroundPopup {
        id: tableBackgroundPopup
        preferencesModel: root.tableController.preferencesModel
    }

    TableShortcutHelp {
        id: shortcutHelpItem
    }

    TableShortcuts {
        tableRoot: root.tableController
        drawCardsEditor: root.drawCardsEditor
        libraryTopCountEditor: root.libraryTopCountEditor
        tokenPicker: root.tokenPicker
        concedeConfirmation: root.concedeConfirmation
        shuffleConfirmation: root.shuffleConfirmation
        mulliganConfirmation: root.mulliganConfirmation
        shortcutHelp: root.shortcutHelp
    }

    Loader {
        anchors.fill: parent
        active: root.tableController.gameSession.sideboarding === true
        sourceComponent: sideboardPanelComponent
    }

    Component {
        id: sideboardPanelComponent

        SideboardPanel {
            objectName: "sideboardPanel"
            anchors.fill: parent
            wsModel: root.tableController.wsModel
            gameTableModel: root.tableController.gameTableModel
            tableModel: root.tableController.sideboardTableModel
            cardCatalogModel: root.tableController.cardCatalogModel
        }
    }
}
