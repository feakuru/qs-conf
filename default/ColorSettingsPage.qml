import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// SettingsWindow's "Colours" category: replaces AppConstants' colours (see
// ShellSettings.colors). The dark and light theme each have their own; the
// tabs switch the desktop's theme (ThemeMode), so the colours being edited
// are always the ones in use. Choosing a colour opens it in ColorEditor.
ColumnLayout {
    id: colorSettingsPage

    // The colours that can be changed, by AppConstants property name. The
    // ones derived from these (e.g. mutedBarColor) follow them.
    readonly property var sections: [
        {
            title: "Backgrounds",
            colors: [
                {
                    key: "barColor",
                    label: "Bars",
                    description: "Tint over blurred windows behind a bar"
                },
                {
                    key: "solidBgColor",
                    label: "Menus and windows",
                    description: "Dropdowns, dialogs, the launcher and this window"
                },
                {
                    key: "cardBgColor",
                    label: "Cards",
                    description: "Notifications, buttons in the keyboard's menu"
                },
                {
                    key: "focusedBgColor",
                    label: "Hovered bar button",
                    description: "Bar widgets, workspaces and the tray under the pointer"
                },
                {
                    key: "focusedSolidBgColor",
                    label: "Hovered menu row",
                    description: "Menu rows under the pointer or a finger"
                },
                {
                    key: "pressedSolidBgColor",
                    label: "Pressed key",
                    description: "On-screen keyboard keys while pressed"
                },
                {
                    key: "dialogScrimColor",
                    label: "Dialog backdrop",
                    description: "Dims the screen behind the log out and power dialog"
                }
            ]
        },
        {
            title: "Text and icons",
            colors: [
                {
                    key: "styledTextColor",
                    label: "Text",
                    description: "All text"
                },
                {
                    key: "styledTextOutlineColor",
                    label: "Text outline",
                    description: "Thin contour around the text"
                },
                {
                    key: "iconColor",
                    label: "Icons",
                    description: "Monochrome icons"
                },
                {
                    key: "mutedIconColor",
                    label: "Muted text and icons",
                    description: "Details, hints and things that are unavailable"
                },
                {
                    key: "iconShadowColor",
                    label: "Icon shadow",
                    description: "Separation around the icons"
                }
            ]
        },
        {
            title: "Accents and states",
            colors: [
                {
                    key: "accentColor",
                    label: "Accent",
                    description: "Menu headers, the focused workspace and window, today"
                },
                {
                    key: "indicatorOnColor",
                    label: "On and selected",
                    description: "Switches, checks, focus rings, things that are on"
                },
                {
                    key: "indicatorOffColor",
                    label: "Off",
                    description: "Things that are off; also muted volume bars"
                },
                {
                    key: "indicatorBorderColor",
                    label: "Borders and separators",
                    description: "Lines between widgets and rows, button borders"
                },
                {
                    key: "dangerColor",
                    label: "Warnings and errors",
                    description: "Errors, disconnected states, delete buttons, full disks"
                },
                {
                    key: "bluetoothColor",
                    label: "Bluetooth",
                    description: "The Bluetooth icon while it's on"
                }
            ]
        },
        {
            title: "Usage bars",
            colors: [
                {
                    key: "indicatorBarColor",
                    label: "Usage",
                    description: "CPU, GPU, volume and brightness bars"
                },
                {
                    key: "memoryBarColor",
                    label: "Memory",
                    description: "RAM, video memory and disk bars"
                }
            ]
        }
    ]
    // The colour open in the editor, or null for the list.
    property var editedColor: null
    property string lastEditedKey: ""
    readonly property int customCount: Object.keys(ShellSettings.colors).length

    // Returns the keyboard focus to the colour row that opened the editor.
    function focusRowForKey(key) {
        function find(item) {
            if (!item) {
                return null;
            }
            if (item.action !== null && item.action !== undefined && item.modelData && item.modelData.key === key) {
                return item;
            }
            let children = item.children;
            if (children) {
                for (let i = 0; i < children.length; i++) {
                    let found = find(children[i]);
                    if (found) {
                        return found;
                    }
                }
            }
            return null;
        }
        let row = find(colorSettingsPage);
        if (row) {
            row.forceActiveFocus(Qt.ShortcutFocusReason);
            SettingsKeyboard.scrollIntoView(row);
        }
    }

    onEditedColorChanged: {
        Qt.callLater(() => {
            if (SettingsKeyboard.active) {
                SettingsKeyboard.refresh();
            }
        });
    }

    spacing: 0

    RowLayout {
        Layout.fillWidth: true
        spacing: 0

        TabMenuItem {
            implicitHeight: 52
            iconName: "moon"
            text: "Dark theme"
            selected: ThemeMode.isDark
            action: () => ThemeMode.setMode(ThemeMode.dark)
        }

        TabMenuItem {
            implicitHeight: 52
            iconName: "sun"
            text: "Light theme"
            selected: !ThemeMode.isDark
            action: () => ThemeMode.setMode(ThemeMode.light)
        }
    }

    DropdownMenuItem {
        implicitHeight: 64
        showSeparator: false

        StyledText {
            anchors.centerIn: undefined
            anchors.fill: parent
            anchors.margins: 10
            horizontalAlignment: Text.AlignLeft
            wrapMode: Text.WordWrap
            font.pixelSize: AppConstants.fontSize(13)
            color: AppConstants.mutedIconColor
            text: ThemeMode.busy ? "Switching the desktop's theme…" : "Theme to edit the colors for. Changing this value will change the current desktop theme."
        }
    }

    Separator {
        vertical: false
        thickness: 1
        Layout.fillWidth: true
    }

    // The list.
    Flickable {
        id: colorList
        visible: colorSettingsPage.editedColor === null
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: colorListColumn.implicitHeight

        ScrollBar.vertical: ScrollBar {
            id: colorListScrollBar
            width: AppConstants.settingsScrollBarWidth
            policy: colorList.contentHeight > colorList.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
        }

        ColumnLayout {
            id: colorListColumn
            width: colorList.width - (colorListScrollBar.policy === ScrollBar.AlwaysOn ? colorListScrollBar.width : 0)
            spacing: 0

            Repeater {
                model: colorSettingsPage.sections
                delegate: ColumnLayout {
                    id: colorSection

                    required property var modelData

                    Layout.fillWidth: true
                    spacing: 0

                    DropdownMenuHeader {
                        text: colorSection.modelData.title
                    }

                    Repeater {
                        model: colorSection.modelData.colors
                        delegate: DropdownMenuItem {
                            id: colorRow

                            required property var modelData
                            readonly property bool isCustom: ShellSettings.colors[modelData.key] !== undefined

                            implicitHeight: 64
                            action: () => {
                                colorSettingsPage.lastEditedKey = colorRow.modelData.key;
                                colorSettingsPage.editedColor = colorRow.modelData;
                            }

                            ColorSwatch {
                                id: rowSwatch
                                anchors.left: parent.left
                                anchors.leftMargin: 16
                                anchors.verticalCenter: parent.verticalCenter
                                width: 40
                                height: 40
                                color: AppConstants[colorRow.modelData.key]
                            }

                            Column {
                                anchors.left: rowSwatch.right
                                anchors.right: customText.left
                                anchors.leftMargin: 14
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                StyledText {
                                    anchors.centerIn: undefined
                                    width: parent.width
                                    horizontalAlignment: Text.AlignLeft
                                    font.pixelSize: AppConstants.fontSize(17)
                                    elide: Text.ElideRight
                                    text: colorRow.modelData.label
                                }

                                StyledText {
                                    anchors.centerIn: undefined
                                    width: parent.width
                                    horizontalAlignment: Text.AlignLeft
                                    font.pixelSize: AppConstants.fontSize(13)
                                    color: AppConstants.mutedIconColor
                                    elide: Text.ElideRight
                                    text: colorRow.modelData.description
                                }
                            }

                            StyledText {
                                id: customText
                                anchors.centerIn: undefined
                                anchors.right: chevronIcon.left
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                visible: colorRow.isCustom
                                width: visible ? implicitWidth : 0
                                font.pixelSize: AppConstants.fontSize(13)
                                color: AppConstants.indicatorOnColor
                                text: "custom"
                            }

                            RecoloredIcon {
                                id: chevronIcon
                                anchors.right: parent.right
                                anchors.rightMargin: 20
                                anchors.verticalCenter: parent.verticalCenter
                                iconWidth: 16
                                iconHeight: 16
                                source: Qt.resolvedUrl("assets/icons/fontawesome/solid/chevron-right.svg")
                                iconColor: AppConstants.mutedIconColor
                            }
                        }
                    }
                }
            }
        }
    }

    Separator {
        visible: colorList.visible
        vertical: false
        thickness: 1
        Layout.fillWidth: true
    }

    IconMenuItem {
        visible: colorList.visible
        implicitHeight: 52
        showSeparator: false
        opacity: colorSettingsPage.customCount > 0 ? 1 : 0.4
        iconNames: ["rotate-left"]
        text: `Reset all ${ThemeMode.isDark ? "dark" : "light"} theme colours`
        textPixelSize: 17
        action: () => ShellSettings.resetColors()
    }

    ColorEditor {
        visible: colorSettingsPage.editedColor !== null
        Layout.fillWidth: true
        Layout.fillHeight: true
        colorKey: colorSettingsPage.editedColor?.key ?? ""
        label: colorSettingsPage.editedColor?.label ?? ""
        description: colorSettingsPage.editedColor?.description ?? ""
        onBackRequested: {
            colorSettingsPage.editedColor = null;
            Qt.callLater(() => {
                colorSettingsPage.focusRowForKey(colorSettingsPage.lastEditedKey);
                if (SettingsKeyboard.active) {
                    SettingsKeyboard.refresh();
                }
            });
        }
    }
}
