import QtQuick
import QtQuick.Layouts

// SettingsWindow's "Startup theme" category: the theme mode applied when the
// shell starts (see ShellSettings.defaultThemeMode).
ColumnLayout {
    id: themeSettingsPage

    function choose(mode: string): void {
        // Only the startup theme; the current theme is changed in UI Colours.
        ShellSettings.setDefaultThemeMode(mode);
    }

    spacing: 0

    DropdownMenuHeader {
        text: "Default theme mode"
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 0

        TabMenuItem {
            implicitHeight: 52
            iconName: "moon"
            text: "Dark"
            selected: ShellSettings.defaultThemeMode === ThemeMode.dark
            action: () => themeSettingsPage.choose(ThemeMode.dark)
        }

        TabMenuItem {
            implicitHeight: 52
            iconName: "sun"
            text: "Light"
            selected: ShellSettings.defaultThemeMode === ThemeMode.light
            action: () => themeSettingsPage.choose(ThemeMode.light)
        }
    }

    DropdownMenuItem {
        implicitHeight: 56
        showSeparator: false

        StyledText {
            anchors.centerIn: undefined
            anchors.fill: parent
            anchors.margins: 12
            horizontalAlignment: Text.AlignLeft
            wrapMode: Text.WordWrap
            font.pixelSize: AppConstants.fontSize(13)
            color: AppConstants.mutedIconColor
            text: "The theme mode the desktop switches to when the shell starts."
        }
    }

    Item {
        Layout.fillHeight: true
    }
}
