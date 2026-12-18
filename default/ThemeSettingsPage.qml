import QtQuick
import QtQuick.Layouts

// SettingsWindow's "Theme" category: the theme mode applied when the shell
// starts (see ShellSettings.defaultThemeMode and ThemeMode).
ColumnLayout {
    id: themeSettingsPage

    function choose(mode: string): void {
        ShellSettings.setDefaultThemeMode(mode);
        // Changes apply right away, so also switch the current theme.
        ThemeMode.setMode(mode);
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
            text: "Applied when the shell starts, and right away when chosen here. Colours has the current theme's colours."
        }
    }

    Item {
        Layout.fillHeight: true
    }
}
