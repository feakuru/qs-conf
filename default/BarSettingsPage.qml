import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// SettingsWindow's "Bar" category: the bars' height and which widgets are
// shown on them (see ShellSettings.barHeight and widgetVisible).
ColumnLayout {
    id: barSettingsPage

    // The widget ids match ShellSettings.widgetVisible callers in shell.qml.
    readonly property var topWidgets: [
        {
            id: "workspaces",
            label: "Workspaces"
        },
        {
            id: "windows",
            label: "Window list"
        },
        {
            id: "tray",
            label: "System tray"
        },
        {
            id: "vpn",
            label: "VPN"
        },
        {
            id: "network",
            label: "Network"
        },
        {
            id: "bluetooth",
            label: "Bluetooth"
        },
        {
            id: "sound",
            label: "Volume"
        },
        {
            id: "screenshots",
            label: "Screenshots"
        },
        {
            id: "keyboard",
            label: "On-screen keyboard"
        },
        {
            id: "keyboardLayout",
            label: "Keyboard layout"
        },
        {
            id: "power",
            label: "Power"
        }
    ]
    readonly property var bottomWidgets: [
        {
            id: "programs",
            label: "Programs"
        },
        {
            id: "lights",
            label: "Lights (on machines with lights)"
        },
        {
            id: "actions",
            label: "Custom actions"
        },
        {
            id: "cpu",
            label: "CPU"
        },
        {
            id: "ram",
            label: "RAM"
        },
        {
            id: "gpu",
            label: "GPU"
        },
        {
            id: "disk",
            label: "Disk"
        },
        {
            id: "dateClock",
            label: "Time and calendar"
        }
    ]
    readonly property bool anyHidden: barSettingsPage.topWidgets.some(widget => !ShellSettings.widgetVisible(widget.id)) || barSettingsPage.bottomWidgets.some(widget => !ShellSettings.widgetVisible(widget.id))

    spacing: 0

    Flickable {
        id: barSettingsFlickable
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: barSettingsColumn.implicitHeight

        ScrollBar.vertical: ScrollBar {
            id: barSettingsScrollBar
            width: AppConstants.settingsScrollBarWidth
            policy: barSettingsFlickable.contentHeight > barSettingsFlickable.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
        }

        ColumnLayout {
            id: barSettingsColumn
            width: barSettingsFlickable.width - (barSettingsScrollBar.policy === ScrollBar.AlwaysOn ? barSettingsScrollBar.width : 0)
            spacing: 0

            SliderMenuItem {
                implicitHeight: 52
                showSeparator: false
                from: ShellSettings.minBarHeight
                to: ShellSettings.maxBarHeight
                step: 1
                value: ShellSettings.barHeight
                iconName: "bars"
                text: `Bar height ${shownValue} px`
                onMoved: value => ShellSettings.setBarHeight(value)
            }

            DropdownMenuHeader {
                text: "Top bar"
            }

            Repeater {
                model: barSettingsPage.topWidgets
                delegate: ToggleMenuItem {
                    required property var modelData

                    text: modelData.label
                    checked: ShellSettings.widgetVisible(modelData.id)
                    toggle: () => ShellSettings.setWidgetVisible(modelData.id, !ShellSettings.widgetVisible(modelData.id))
                }
            }

            DropdownMenuHeader {
                text: "Bottom bar"
            }

            Repeater {
                model: barSettingsPage.bottomWidgets
                delegate: ToggleMenuItem {
                    required property var modelData

                    text: modelData.label
                    checked: ShellSettings.widgetVisible(modelData.id)
                    toggle: () => ShellSettings.setWidgetVisible(modelData.id, !ShellSettings.widgetVisible(modelData.id))
                }
            }
        }
    }

    Separator {
        vertical: false
        thickness: 1
        Layout.fillWidth: true
    }

    IconMenuItem {
        implicitHeight: 52
        showSeparator: false
        opacity: barSettingsPage.anyHidden ? 1 : 0.4
        iconNames: ["rotate-left"]
        text: "Show all bar widgets"
        textPixelSize: 17
        action: () => ShellSettings.showAllBarWidgets()
    }
}
