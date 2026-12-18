import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// The shell's settings (see ShellSettings), centred on the screen: the
// categories on the left, the chosen one's page on the right. Changes apply
// right away, so there is nothing to save. Opened from ShellControlsMenu.
//
// Like CustomActionEditor, it uses its own layer-shell window, because its
// search fields need keyboard focus, which popups can't reliably get. It
// closes on Escape, with its close button, or when a dropdown is opened.
PanelWindow {
    id: settingsWindow

    // In the order of the page selectors in the sourceComponent switch below.
    readonly property var categories: [
        {
            title: "Font",
            iconName: "font"
        },
        {
            title: "Colours",
            iconName: "palette"
        },
        {
            title: "Theme",
            iconName: "circle-half-stroke"
        },
        {
            title: "Bar",
            iconName: "bars"
        },
        {
            title: "Notifications",
            iconName: "bell"
        },
        {
            title: "Keyboard",
            iconName: "keyboard"
        }
    ]
    property int categoryIndex: 0

    function open() {
        Dropdowns.current = settingsWindow;
        settingsWindow.visible = true;
        Qt.callLater(() => contentLoader.item?.forceActiveFocus(Qt.ShortcutFocusReason));
    }

    function close() {
        settingsWindow.visible = false;
        if (Dropdowns.current === settingsWindow) {
            Dropdowns.current = null;
        }
    }

    Connections {
        target: Dropdowns
        function onCurrentChanged() {
            if (Dropdowns.current !== settingsWindow && settingsWindow.visible) {
                settingsWindow.close();
            }
        }
    }

    screen: AppConstants.primaryScreen
    visible: false
    // Exclusive rather than on-demand: see ProgramPicker.
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    color: AppConstants.solidBgColor

    ShellPrompt {
        window: settingsWindow
    }

    implicitWidth: 780
    implicitHeight: Math.min(700, (screen?.height ?? 800) - 100)

    // Built only while the settings are open, and torn down when they close.
    Loader {
        id: contentLoader
        anchors.fill: parent
        active: settingsWindow.visible

        sourceComponent: Component {
            Item {
                id: keyHandler
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: settingsWindow.close()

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
                            text: "Settings"
                        }

                        IconMenuItem {
                            Layout.fillWidth: false
                            implicitWidth: 60
                            implicitHeight: 56
                            showSeparator: false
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
                            implicitWidth: 220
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
                                        action: () => {
                                            settingsWindow.categoryIndex = index;
                                        }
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
                                    return fontPageComponent;
                                case 1:
                                    return colorPageComponent;
                                case 2:
                                    return themePageComponent;
                                case 3:
                                    return barPageComponent;
                                case 4:
                                    return notificationPageComponent;
                                default:
                                    return keyboardPageComponent;
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: fontPageComponent
        FontSettingsPage {
            onCloseRequested: settingsWindow.close()
        }
    }

    Component {
        id: colorPageComponent
        ColorSettingsPage {
            onCloseRequested: settingsWindow.close()
        }
    }

    Component {
        id: themePageComponent
        ThemeSettingsPage {}
    }

    Component {
        id: barPageComponent
        BarSettingsPage {}
    }

    Component {
        id: notificationPageComponent
        NotificationSettingsPage {}
    }

    Component {
        id: keyboardPageComponent
        OskSettingsPage {
            onCloseRequested: settingsWindow.close()
        }
    }
}
