import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// The shell's settings (see ShellSettings) as a normal compositor-managed
// window: the categories on the left, the chosen one's page on the right.
// Changes apply right away, so there is nothing to save. Opened from
// ShellControlsMenu, or with `qs ipc call settings toggle`.
//
// Standard keyboard focus navigation (Tab/Shift+Tab, Enter/Space, arrows, and
// Alt+Up/Down for sections); see SettingsKeyboard. Ctrl+. toggles the key
// hint badges. Escape deliberately does nothing.
FloatingWindow {
    id: settingsWindow

    // In the order of the page selectors in the sourceComponent switch below.
    readonly property var categories: [
        {
            title: "Bar",
            iconName: "bars"
        },
        {
            title: "On-Screen\nKeyboard",
            iconName: "keyboard"
        },
        {
            title: "Font",
            iconName: "font"
        },
        {
            title: "Startup theme",
            iconName: "circle-half-stroke"
        },
        {
            title: "UI Colours",
            iconName: "palette"
        },
        {
            title: "Notifications",
            iconName: "bell"
        }
    ]
    property int categoryIndex: 0

    function open() {
        settingsWindow.visible = true;
        Qt.callLater(() => {
            if (settingsWindow.visible) {
                settingsWindow.focusCurrentSection();
            }
        });
    }

    function close() {
        settingsWindow.visible = false;
    }

    function selectCategory(index) {
        let count = settingsWindow.categories.length;
        settingsWindow.categoryIndex = ((index % count) + count) % count;
    }

    function focusCurrentSection() {
        if (SettingsKeyboard.active) {
            SettingsKeyboard.refresh();
            SettingsKeyboard.focusFirst();
        }
    }

    onCategoryIndexChanged: {
        Qt.callLater(() => {
            if (settingsWindow.visible) {
                settingsWindow.focusCurrentSection();
            }
        });
    }

    onVisibleChanged: {
        if (!settingsWindow.visible && SettingsKeyboard.active) {
            SettingsKeyboard.stop();
        }
    }

    onClosed: {
        settingsWindow.visible = false;
    }

    title: "Quickshell Settings"
    visible: false
    color: AppConstants.solidBgColor
    implicitWidth: 780
    implicitHeight: Math.min(700, (AppConstants.primaryScreen?.height ?? 800) - 100)
    minimumSize: Qt.size(520, 420)

    IpcHandler {
        target: "settings"

        function toggle(): void {
            if (settingsWindow.visible) {
                settingsWindow.close();
            } else {
                settingsWindow.open();
            }
        }

        function open(): void {
            settingsWindow.open();
        }

        function close(): void {
            settingsWindow.close();
        }
    }

    // Built only while the settings are open, and torn down when they close.
    Loader {
        id: contentLoader
        anchors.fill: parent
        active: settingsWindow.visible

        onLoaded: {
            if (SettingsKeyboard.active) {
                SettingsKeyboard.refresh();
            }
        }

        sourceComponent: Component {
            Item {
                id: keyHandler
                anchors.fill: parent
                focus: true

                Component.onCompleted: {
                    SettingsKeyboard.start(keyHandler);
                    Qt.callLater(() => {
                        if (settingsWindow.visible) {
                            settingsWindow.focusCurrentSection();
                        }
                    });
                }
                Component.onDestruction: SettingsKeyboard.stop()

                Shortcut {
                    sequence: "Ctrl+."
                    context: Qt.WindowShortcut
                    onActivated: SettingsKeyboard.toggleLabels()
                }

                Shortcut {
                    sequence: "Alt+Down"
                    context: Qt.WindowShortcut
                    onActivated: settingsWindow.selectCategory(settingsWindow.categoryIndex + 1)
                }

                Shortcut {
                    sequence: "Alt+Up"
                    context: Qt.WindowShortcut
                    onActivated: settingsWindow.selectCategory(settingsWindow.categoryIndex - 1)
                }

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        event.accepted = true;
                        return;
                    }
                    if (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown) {
                        event.accepted = true;
                        SettingsKeyboard.scrollVisiblePage(event.key === Qt.Key_PageDown ? 1 : -1);
                        return;
                    }
                    // Ctrl+. also on non-US layouts (QWERTY period keycode),
                    // where the Shortcut above may not match.
                    if ((event.modifiers & Qt.ControlModifier) !== 0 && (event.modifiers & (Qt.AltModifier | Qt.MetaModifier)) === 0 && (event.key === Qt.Key_Period || event.nativeScanCode === 60)) {
                        event.accepted = true;
                        SettingsKeyboard.toggleLabels();
                        return;
                    }
                    if (SettingsKeyboard.handleKey(event)) {
                        event.accepted = true;
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0

                    // Title bar.
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        RecoloredIcon {
                            Layout.leftMargin: 20
                            iconWidth: 22
                            iconHeight: 22
                            source: Qt.resolvedUrl("assets/icons/fontawesome/solid/sliders.svg")
                            iconColor: AppConstants.iconColor
                        }

                        StyledText {
                            anchors.centerIn: undefined
                            Layout.fillWidth: true
                            Layout.leftMargin: 12
                            horizontalAlignment: Text.AlignLeft
                            font.pixelSize: AppConstants.fontSize(20)
                            bold: true
                            text: "Quickshell Settings"
                        }

                        IconMenuItem {
                            Layout.fillWidth: false
                            implicitWidth: 60
                            implicitHeight: 56
                            showSeparator: false
                            settingsKeyboardItem: false
                            iconNames: ["xmark"]
                            action: () => settingsWindow.close()
                        }
                    }

                    Separator {
                        vertical: false
                        thickness: 1
                        Layout.fillWidth: true
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 0

                        // The category list.
                        Item {
                            implicitWidth: 260
                            Layout.fillHeight: true

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.topMargin: 6
                                spacing: 0

                                Repeater {
                                    model: settingsWindow.categories
                                    delegate: SettingsCategoryItem {
                                        required property var modelData
                                        required property int index

                                        iconName: modelData.iconName
                                        text: modelData.title
                                        selected: index === settingsWindow.categoryIndex
                                        action: () => settingsWindow.selectCategory(index)
                                    }
                                }

                                Item {
                                    Layout.fillHeight: true
                                }
                            }
                        }

                        Separator {
                            thickness: 1
                            Layout.fillHeight: true
                        }

                        Loader {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            sourceComponent: {
                                switch (settingsWindow.categoryIndex) {
                                case 0:
                                    return barPageComponent;
                                case 1:
                                    return keyboardPageComponent;
                                case 2:
                                    return fontPageComponent;
                                case 3:
                                    return themePageComponent;
                                case 4:
                                    return colorPageComponent;
                                default:
                                    return notificationPageComponent;
                                }
                            }

                            onLoaded: {
                                if (SettingsKeyboard.active) {
                                    SettingsKeyboard.refresh();
                                }
                            }
                        }
                    }

                    Separator {
                        vertical: false
                        thickness: 1
                        Layout.fillWidth: true
                    }

                    // Always-visible shortcut hints, including the state of
                    // the key hints toggle. Flow wraps whole hints onto the
                    // next line when the window is too narrow; a hint never
                    // wraps internally (clipped if even one doesn't fit).
                    Flow {
                        Layout.fillWidth: true
                        Layout.leftMargin: 16
                        Layout.rightMargin: 16
                        Layout.topMargin: 6
                        Layout.bottomMargin: 6
                        spacing: 8
                        clip: true

                        StyledText {
                            anchors.centerIn: undefined
                            font.pixelSize: AppConstants.fontSize(13)
                            color: AppConstants.mutedIconColor
                            text: "Alt + ↑/↓  Switch section"
                        }

                        StyledText {
                            anchors.centerIn: undefined
                            font.pixelSize: AppConstants.fontSize(13)
                            color: AppConstants.mutedIconColor
                            text: "Tab / Shift+Tab  Move focus"
                        }

                        StyledText {
                            anchors.centerIn: undefined
                            font.pixelSize: AppConstants.fontSize(13)
                            color: SettingsKeyboard.labelsShown ? AppConstants.indicatorOnColor : AppConstants.mutedIconColor
                            bold: SettingsKeyboard.labelsShown
                            text: "Ctrl + .  Keyboard hints"
                        }
                    }
                }
            }
        }
    }

    Component {
        id: barPageComponent
        BarSettingsPage {}
    }

    Component {
        id: keyboardPageComponent
        OskSettingsPage {}
    }

    Component {
        id: fontPageComponent
        FontSettingsPage {}
    }

    Component {
        id: themePageComponent
        ThemeSettingsPage {}
    }

    Component {
        id: colorPageComponent
        ColorSettingsPage {}
    }

    Component {
        id: notificationPageComponent
        NotificationSettingsPage {}
    }
}
