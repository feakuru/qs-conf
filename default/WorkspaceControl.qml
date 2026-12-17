import Quickshell
import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import Quickshell.Widgets

// The workspace pills and a button for a new workspace. At most
// `maxShownPills` pills wide (less if the bar has no room, see shell.qml); the
// rest can be dragged into view, and the focused workspace is kept in view.
Item {
    id: wsControlContainer
    // The "+" button stays outside of the scrolling pills.
    implicitWidth: Math.min(wsControlRow.implicitWidth, shownPillsWidth) + addWsButton.implicitWidth + 2 * addWsButton.anchors.margins
    Layout.fillHeight: true

    readonly property int maxShownPills: 10
    readonly property real pillMargin: 5
    // The bar hints keys that scroll the pills, and by how many workspaces
    // (see DropdownHints).
    readonly property string scrollLeftKey: "<"
    readonly property string scrollRightKey: ">"
    readonly property int keyboardScrollStep: 3

    // Up to the right edge of the last pill that is always shown.
    readonly property real shownPillsWidth: {
        // Any change of the pills changes the row's width, so this also
        // re-evaluates when the pills get recreated.
        let rowWidth = wsControlRow.implicitWidth;
        let lastPill = wsRepeater.count > maxShownPills ? wsRepeater.itemAt(maxShownPills - 1) : null;
        return lastPill ? lastPill.x + lastPill.width + pillMargin : rowWidth;
    }

    readonly property int focusedIndex: {
        let focused = Hyprland.focusedWorkspace;
        return focused ? currentWorkspaces.findIndex(ws => ws.id === focused.id) : -1;
    }
    // Later: the pills of a new workspace may not exist yet.
    onFocusedIndexChanged: Qt.callLater(wsControlContainer.revealFocused)

    // Positions and sizes the pills now rather than before the next frame:
    // they are recreated whenever the workspaces change, and each pill's own
    // row only gets its width when it's polished.
    function layOutPills() {
        for (let i = 0; i < wsRepeater.count; i++) {
            let pill = wsRepeater.itemAt(i);
            if (pill) {
                pill.layOutContent();
            }
        }
        wsControlRow.ensurePolished();
    }

    function revealFocused() {
        let pill = wsRepeater.itemAt(wsControlContainer.focusedIndex);
        if (!pill) {
            return;
        }
        wsControlContainer.layOutPills();
        wsScrollArea.reveal(pill.x - pillMargin, pill.x + pill.width + pillMargin);
    }

    // Scrolls the pills by `steps` workspaces (negative: to the left).
    function scrollBy(steps) {
        wsControlContainer.layOutPills();
        let lefts = [];
        for (let i = 0; i < wsRepeater.count; i++) {
            let pill = wsRepeater.itemAt(i);
            if (pill) {
                lefts.push(pill.x - pillMargin);
            }
        }
        wsScrollArea.scrollByItems(lefts, steps);
    }

    property var currentWorkspaces: {
        let workspaces = new Array();
        let firstWs = Hyprland.workspaces.values[0];
        // Hyprland hasn't reported any workspaces yet (e.g. right at startup).
        if (!firstWs) {
            return workspaces;
        }
        if (firstWs.id > 1) {
            for (let idx = 1; idx < firstWs.id; idx++) {
                workspaces.push({
                    id: idx,
                    toplevels: {
                        values: []
                    }
                });
            }
        }
        for (let idx = 0; idx < Hyprland.workspaces.values.length; idx++) {
            if (idx > 0 && Hyprland.workspaces.values[idx].id > Hyprland.workspaces.values[idx - 1].id + 1) {
                for (let subid = Hyprland.workspaces.values[idx - 1].id + 1; subid < Hyprland.workspaces.values[idx].id; subid++) {
                    workspaces.push({
                        id: subid,
                        toplevels: {
                            values: []
                        }
                    });
                }
            }
            workspaces.push(Hyprland.workspaces.values[idx]);
        }
        return workspaces;
    }

    BarScrollArea {
        id: wsScrollArea
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Math.max(0, parent.width - addWsButton.width - 2 * addWsButton.anchors.margins)
        contentWidth: wsControlRow.implicitWidth
        leftHintKey: wsControlContainer.scrollLeftKey
        rightHintKey: wsControlContainer.scrollRightKey

        onWidthChanged: Qt.callLater(wsControlContainer.revealFocused)

        RowLayout {
            id: wsControlRow
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            Repeater {
                id: wsRepeater
                // ScriptModel keeps existing pills when the list changes.
                model: ScriptModel {
                    values: wsControlContainer.currentWorkspaces
                }
                delegate: Rectangle {
                    required property var modelData
                    implicitWidth: wsPillContent.implicitWidth
                    implicitHeight: 32
                    Layout.margins: wsControlContainer.pillMargin
                    border.width: 3
                    border.color: AppConstants.accentColor
                    color: modelData.focused ? AppConstants.accentColor : wsMouseArea.containsMouse ? AppConstants.focusedBgColor : "transparent"
                    radius: 7

                    function layOutContent() {
                        wsPillContent.ensurePolished();
                    }

                    Row {
                        id: wsPillContent
                        anchors.verticalCenter: parent.verticalCenter
                        rightPadding: modelData.toplevels.values.length > 0 ? 4 : 0

                        StyledText {
                            anchors.centerIn: undefined
                            anchors.verticalCenter: parent.verticalCenter
                            leftPadding: 11
                            rightPadding: 11
                            text: `${modelData.id}`
                        }

                        Repeater {
                            // Keys, so unchanged app icons aren't recreated.
                            model: ScriptModel {
                                values: [...new Set(modelData.toplevels.values.filter(item => item.wayland != null).map(item => item.wayland.appId.toLowerCase()))]
                            }
                            delegate: IconImage {
                                required property var modelData
                                anchors.verticalCenter: parent.verticalCenter
                                width: 22
                                height: 22
                                implicitSize: 22
                                source: Quickshell.iconPath(modelData.toLowerCase(), "application-x-executable")
                                mipmap: true
                            }
                        }
                    }

                    MouseArea {
                        id: wsMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            Hyprland.dispatch(`hl.dsp.focus({ workspace = "${modelData.id}" })`);
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        id: addWsButton
        anchors.left: wsScrollArea.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: 2
        implicitWidth: 26
        implicitHeight: 26
        border.width: 3
        border.color: AppConstants.accentColor
        color: addWsMouseArea.containsMouse ? AppConstants.focusedBgColor : "transparent"
        radius: 9

        StyledText {
            font.pixelSize: AppConstants.fontSize(16)
            text: "+"
        }

        MouseArea {
            id: addWsMouseArea
            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                Hyprland.dispatch("hl.dsp.focus({ workspace = \"emptyn\" })");
            }
        }
    }

    // Above the pills, so that the wheel switches workspaces instead of
    // scrolling them. It only takes wheel events; clicks and drags go through.
    Item {
        anchors.fill: parent

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: wheelEvent => {
                // because inconsistency has been observed
                let delta = wheelEvent.angleDelta.x ? wheelEvent.angleDelta.x : wheelEvent.angleDelta.y;
                if (delta > 0) {
                    Hyprland.dispatch("hl.dsp.focus({ workspace = \"-1\" })");
                } else if (delta < 0) {
                    Hyprland.dispatch("hl.dsp.focus({ workspace = \"+1\" })");
                }
            }
        }
    }
}
