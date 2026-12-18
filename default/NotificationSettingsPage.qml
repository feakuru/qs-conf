import QtQuick
import QtQuick.Layouts

// SettingsWindow's "Notifications" category: do-not-disturb and the toasts'
// defaults (see ShellSettings and NotificationCenter).
ColumnLayout {
    id: notificationSettingsPage

    spacing: 0

    DropdownMenuHeader {
        text: "Popups"
    }

    ToggleMenuItem {
        text: "Do not disturb"
        checked: ShellSettings.doNotDisturb
        toggle: () => ShellSettings.setDoNotDisturb(!ShellSettings.doNotDisturb)
    }

    SliderMenuItem {
        implicitHeight: 52
        from: ShellSettings.minMaxToasts
        to: ShellSettings.maxMaxToasts
        step: 1
        value: ShellSettings.maxToasts
        iconName: "layer-group"
        text: `Max ${shownValue} toast${shownValue === 1 ? "" : "s"}`
        onMoved: value => ShellSettings.setMaxToasts(value)
    }

    SliderMenuItem {
        implicitHeight: 52
        from: 0
        to: Math.round(ShellSettings.maxToastTimeoutMs / 1000)
        step: 1
        value: Math.round(ShellSettings.defaultToastTimeout / 1000)
        iconName: "clock"
        text: shownValue === 0 ? "Toast timeout: until dismissed" : `Toast timeout ${shownValue} s`
        onMoved: value => ShellSettings.setDefaultToastTimeout(value * 1000)
    }

    DropdownMenuItem {
        implicitHeight: 84
        showSeparator: false

        StyledText {
            anchors.centerIn: undefined
            anchors.fill: parent
            anchors.margins: 12
            horizontalAlignment: Text.AlignLeft
            wrapMode: Text.WordWrap
            font.pixelSize: AppConstants.fontSize(13)
            color: AppConstants.mutedIconColor
            text: "Do not disturb keeps all but critical notifications out of the toasts; they still appear in the notification area. Apps can set their own timeout, and critical toasts stay until dismissed."
        }
    }

    Item {
        Layout.fillHeight: true
    }
}
