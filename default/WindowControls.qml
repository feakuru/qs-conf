import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

// Windows of the focused workspace. Fills the remaining width of the bar and
// can be dragged sideways when there are more windows than fit.
Item {
    id: windowControls
    Layout.fillWidth: true
    Layout.fillHeight: true
    // Room for one and a half of the widest pill at least (the workspaces
    // leave it free, see shell.qml).
    Layout.minimumWidth: hasWindows ? 1.5 * widestPillWidth + windowPillsRow.spacing + windowPillsScrollArea.anchors.rightMargin : 0

    readonly property var focusedWorkspace: Hyprland.focusedWorkspace
    readonly property int workspaceId: focusedWorkspace ? focusedWorkspace.id : 0
    readonly property var windows: focusedWorkspace && focusedWorkspace.toplevels ? focusedWorkspace.toplevels.values : []
    readonly property bool hasWindows: windows.length > 0
    readonly property int maxTitleLength: 16
    // The bar hints keys that scroll the pills, and by how many windows (see
    // DropdownHints).
    readonly property string scrollLeftKey: ","
    readonly property string scrollRightKey: "."
    readonly property int keyboardScrollStep: 1

    readonly property real widestPillWidth: {
        // Only read for the dependency: any change of the pills changes the
        // row's width, so this also re-evaluates when they get recreated.
        void windowPillsRow.implicitWidth;
        let widest = 0;
        for (let i = 0; i < windowPillsRepeater.count; i++) {
            let pill = windowPillsRepeater.itemAt(i);
            if (pill) {
                widest = Math.max(widest, pill.implicitWidth);
            }
        }
        return widest;
    }

    onFocusedWorkspaceChanged: WindowActions.scheduleRefresh()

    function shortenTitle(title) {
        // Spread into code points so that emoji etc. are never cut in half.
        let characters = [...title];
        if (characters.length <= windowControls.maxTitleLength) {
            return title;
        }
        return characters.slice(0, windowControls.maxTitleLength).join("") + "…";
    }

    // Scrolls the pills so that `pill` is in view, e.g. before its menu opens
    // (the popup is anchored to it, and it can be scrolled off).
    function revealPill(pill) {
        windowPillsScrollArea.reveal(pill.x, pill.x + pill.width);
    }

    // Scrolls the pills by `steps` windows (negative: to the left).
    function scrollBy(steps) {
        // The row positions the pills only before the next frame.
        windowPillsRow.ensurePolished();
        let lefts = [];
        for (let i = 0; i < windowPillsRepeater.count; i++) {
            let pill = windowPillsRepeater.itemAt(i);
            if (pill) {
                lefts.push(pill.x);
            }
        }
        windowPillsScrollArea.scrollByItems(lefts, steps);
    }

    BarScrollArea {
        id: windowPillsScrollArea
        anchors.fill: parent
        anchors.rightMargin: 5
        contentWidth: windowPillsRow.implicitWidth
        leftHintKey: windowControls.scrollLeftKey
        rightHintKey: windowControls.scrollRightKey

        Row {
            id: windowPillsRow
            height: parent.height
            spacing: 6

            Repeater {
                id: windowPillsRepeater
                model: windowControls.windows

                // A click focuses the window; a right click or a press and
                // hold (meant for touch) opens the window's actions.
                delegate: DropdownMenu {
                    id: windowPill

                    required property var modelData

                    readonly property string windowTitle: modelData.title ? modelData.title : (modelData.wayland ? modelData.wayland.title : "")
                    readonly property bool isFloating: modelData.lastIpcObject ? modelData.lastIpcObject.floating === true : false

                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: 32
                    radius: 7
                    border.width: 1
                    border.color: modelData.activated ? AppConstants.accentColor : AppConstants.indicatorBorderColor
                    color: modelData.activated ? AppConstants.accentColor : windowPill.toggleMouseAreaContainsMouse || windowPill.menuVisible ? AppConstants.focusedBgColor : "transparent"

                    leftPadding: 8
                    // Room for the close button on the right.
                    rightPadding: windowPillCloseSeparator.width + windowPillCloseButton.width + windowPillCloseButton.anchors.rightMargin + 6
                    toggleText: windowControls.shortenTitle(windowPill.windowTitle)
                    toggleTextFont.pixelSize: AppConstants.fontSize(16)

                    // The separator shows touch users where the window's own
                    // pressable area ends and the close button begins.
                    Separator {
                        id: windowPillCloseSeparator
                        anchors.right: windowPillCloseButton.left
                        anchors.verticalCenter: parent.verticalCenter
                        thickness: 1
                        length: 20
                    }

                    // All of the pill right of the separator (inside its
                    // border) closes the window.
                    WindowActionButton {
                        id: windowPillCloseButton
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.margins: windowPill.border.width
                        implicitWidth: 30
                        radius: windowPill.radius - windowPill.border.width
                        iconName: "xmark"
                        activeIconColor: AppConstants.dangerColor
                        action: () => {
                            windowPill.closeMenu();
                            WindowActions.closeWindow(windowPill.modelData);
                        }
                    }

                    toggleOnClick: false
                    handlesPressAndHold: true
                    pressAndHoldInterval: 300
                    // Their number changes with the windows, which would shift
                    // the keys of all the menus to their right, so they get
                    // digits.
                    showsHint: false
                    showsDigitHint: true

                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) {
                            windowPill.toggleMenu();
                            return;
                        }
                        windowPill.closeMenu();
                        WindowActions.focusWindow(windowPill.modelData);
                    }
                    onPressAndHold: windowPill.openMenu()
                    onMenuVisibleChanged: {
                        if (menuVisible) {
                            windowControls.revealPill(windowPill);
                        }
                    }

                    menuWidth: 220
                    menuContent: [
                        // The pill only shows a shortened title.
                        DropdownMenuItem {
                            Layout.preferredHeight: Math.max(42, windowTitleText.implicitHeight + 24)

                            StyledText {
                                id: windowTitleText
                                anchors.centerIn: undefined
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 12
                                horizontalAlignment: Text.AlignLeft
                                font.pixelSize: AppConstants.fontSize(16)
                                textFormat: Text.PlainText
                                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                                maximumLineCount: 3
                                elide: Text.ElideRight
                                text: windowPill.windowTitle
                            }
                        },
                        DropdownMenuHeader {
                            text: "Move to workspace"
                        },
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            columnSpacing: 0
                            rowSpacing: 0

                            IconMenuItem {
                                enabled: windowControls.workspaceId > 1
                                opacity: enabled ? 1 : 0.5
                                iconNames: ["arrow-left"]
                                text: enabled ? `${windowControls.workspaceId - 1}` : ""
                                textPixelSize: 17
                                navKey: "p"
                                action: () => {
                                    windowPill.closeMenu();
                                    WindowActions.moveWindowToWorkspace(windowPill.modelData, windowControls.workspaceId - 1);
                                }
                            }
                            IconMenuItem {
                                iconNames: ["arrow-right"]
                                text: `${windowControls.workspaceId + 1}`
                                textPixelSize: 17
                                navKey: "n"
                                action: () => {
                                    windowPill.closeMenu();
                                    WindowActions.moveWindowToWorkspace(windowPill.modelData, windowControls.workspaceId + 1);
                                }
                            }
                        },
                        DropdownMenuHeader {
                            text: "Window"
                        },
                        // Tap-to-toggle, showing the current mode (like the
                        // theme toggle in PowerIndicator).
                        IconMenuItem {
                            iconNames: [windowPill.isFloating ? "window-restore" : "table-columns"]
                            text: windowPill.isFloating ? "floating" : "tiled"
                            textPixelSize: 17
                            navKey: "f"
                            action: () => WindowActions.toggleWindowFloating(windowPill.modelData)
                        },
                        IconMenuItem {
                            iconNames: ["camera"]
                            text: "screenshot"
                            textPixelSize: 17
                            navKey: "s"
                            action: () => {
                                windowPill.closeMenu();
                                Screenshots.captureWindow(windowPill.modelData);
                            }
                        }
                    ]
                }
            }
        }
    }
}
