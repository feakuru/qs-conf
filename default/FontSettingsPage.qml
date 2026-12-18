import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// SettingsWindow's "Font" category: picks ShellSettings.fontFamily. Each font
// is shown in itself, and choosing one applies it right away. "Suggested"
// lists a few fonts that suit the bar; "All fonts" lists every installed
// family, filtered by the search field.
ColumnLayout {
    id: fontSettingsPage

    // Proportional fonts first; the list only shows the installed ones.
    readonly property var suggestedFamilies: ["Adwaita Sans", "Roboto", "Roboto Condensed", "Noto Sans", "Libertinus Sans", "URW Gothic", "Open Sans", "Nimbus Sans Narrow", ShellSettings.defaultFontFamily]
    property bool showAll: false

    readonly property var shownFamilies: {
        let installed = ShellSettings.installedFontFamilies;
        if (!fontSettingsPage.showAll) {
            let families = fontSettingsPage.suggestedFamilies.filter(family => installed.includes(family));
            // The chosen font is always listed, so the check mark is in view.
            if (!families.includes(ShellSettings.fontFamily)) {
                families.unshift(ShellSettings.fontFamily);
            }
            return families;
        }
        let query = searchField.text.trim().toLowerCase();
        return query === "" ? installed : installed.filter(family => family.toLowerCase().includes(query));
    }

    spacing: 0

    DropdownMenuHeader {
        text: "Size and weight"
    }

    SliderMenuItem {
        implicitHeight: 52
        showSeparator: false
        from: Math.round(ShellSettings.minFontScale * 100)
        to: Math.round(ShellSettings.maxFontScale * 100)
        step: 5
        value: Math.round(ShellSettings.fontScale * 100)
        iconName: "text-height"
        text: `Size ${shownValue}%`
        onMoved: value => ShellSettings.setFontScale(value / 100)
    }

    // Shows the weights in steps of 100; a font without one of them shows
    // the nearest one it has.
    SliderMenuItem {
        id: weightSlider

        readonly property var weightNames: ["Thin", "Extra light", "Light", "Regular", "Medium", "Semibold", "Bold", "Extra bold", "Black"]
        readonly property int shownWeight: ShellSettings.roundWeight(shownValue)

        implicitHeight: 52
        from: 100
        to: 900
        step: 100
        value: ShellSettings.fontWeight
        iconName: "font"
        text: `${weightNames[shownWeight / 100 - 1]} (${shownWeight})`
        onMoved: value => ShellSettings.setFontWeight(value)
    }

    DropdownMenuHeader {
        text: "Family"
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 0

        TabMenuItem {
            implicitHeight: 52
            iconName: "star"
            text: "Suggested"
            selected: !fontSettingsPage.showAll
            action: () => {
                fontSettingsPage.showAll = false;
            }
        }

        TabMenuItem {
            implicitHeight: 52
            iconName: "list"
            text: "All fonts"
            selected: fontSettingsPage.showAll
            action: () => {
                fontSettingsPage.showAll = true;
            }
        }
    }

    DropdownMenuItem {
        visible: fontSettingsPage.showAll
        implicitHeight: 52
        showSeparator: false

        TextField {
            id: searchField
            anchors.fill: parent
            anchors.margins: 6
            font.pixelSize: AppConstants.fontSize(17)
            font.family: AppConstants.defaultFont
            font.weight: AppConstants.fontWeight
            placeholderText: "Search fonts"
            activeFocusOnTab: true
        }
    }

    // The list is one keyboard focus stop: arrows move the current font,
    // Enter/Space applies it (the rows themselves aren't Tab stops).
    Item {
        id: fontListArea

        visible: fontSettingsPage.shownFamilies.length > 0
        Layout.fillWidth: true
        Layout.fillHeight: true
        property string navKey: ""
        readonly property bool settingsFocusable: SettingsKeyboard.isSettingsItem(fontListArea) && fontListArea.visible && fontList.count > 0
        activeFocusOnTab: fontListArea.settingsFocusable

        function applyCurrent() {
            if (fontList.count === 0) {
                return;
            }
            let index = Math.max(0, fontList.currentIndex);
            let family = fontSettingsPage.shownFamilies[index];
            if (family !== undefined) {
                ShellSettings.setFontFamily(family);
                fontList.currentIndex = index;
                if (SettingsKeyboard.labelsShown) {
                    Qt.callLater(() => {
                        if (SettingsKeyboard.active) {
                            SettingsKeyboard.refresh();
                        }
                    });
                }
            }
        }

        onActiveFocusChanged: {
            if (activeFocus) {
                if (fontList.currentIndex < 0 || fontList.currentIndex >= fontList.count) {
                    fontList.currentIndex = 0;
                }
                fontList.positionViewAtIndex(fontList.currentIndex, ListView.Contain);
            }
        }

        Keys.onPressed: event => {
            if (!fontListArea.activeFocus || !fontListArea.settingsFocusable) {
                return;
            }
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                event.accepted = true;
                fontListArea.applyCurrent();
                return;
            }
            if (fontList.count === 0) {
                return;
            }
            let index = Math.max(0, fontList.currentIndex);
            switch (event.key) {
            case Qt.Key_Up:
                index = Math.max(0, index - 1);
                break;
            case Qt.Key_Down:
                index = Math.min(fontList.count - 1, index + 1);
                break;
            case Qt.Key_Home:
                index = 0;
                break;
            case Qt.Key_End:
                index = fontList.count - 1;
                break;
            default:
                return;
            }
            event.accepted = true;
            fontList.currentIndex = index;
            fontList.positionViewAtIndex(index, ListView.Contain);
        }

        ListView {
            id: fontList
            anchors.fill: parent
            focus: false
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: fontSettingsPage.shownFamilies

            onCountChanged: {
                if (currentIndex >= count) {
                    currentIndex = count - 1;
                }
            }

            ScrollBar.vertical: ScrollBar {
                width: AppConstants.settingsScrollBarWidth
                policy: fontList.contentHeight > fontList.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
            }

            delegate: DropdownMenuItem {
                id: fontChoice

                required property string modelData
                required property int index
                readonly property bool chosen: modelData === ShellSettings.fontFamily

                width: ListView.view.width
                implicitHeight: 68
                settingsKeyboardItem: false
                settingsClickFocus: fontListArea
                settingsHighlighted: fontListArea.activeFocus && fontList.currentIndex === fontChoice.index
                settingsClicked: () => {
                    fontList.currentIndex = fontChoice.index;
                }
                action: () => ShellSettings.setFontFamily(fontChoice.modelData)

            Column {
                anchors.left: parent.left
                anchors.right: chosenIcon.left
                anchors.leftMargin: 16
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                StyledText {
                    anchors.centerIn: undefined
                    width: parent.width
                    horizontalAlignment: Text.AlignLeft
                    font.family: fontChoice.modelData
                    font.pixelSize: AppConstants.fontSize(20)
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: fontChoice.modelData
                }

                StyledText {
                    anchors.centerIn: undefined
                    width: parent.width
                    horizontalAlignment: Text.AlignLeft
                    font.family: fontChoice.modelData
                    font.pixelSize: AppConstants.fontSize(14)
                    elide: Text.ElideRight
                    color: AppConstants.mutedIconColor
                    text: (fontChoice.modelData === ShellSettings.defaultFontFamily ? "Default · " : "") + "Wi-Fi 100% · 12:45 · 0123456789"
                }
            }

            RecoloredIcon {
                id: chosenIcon
                anchors.right: parent.right
                anchors.rightMargin: 24
                anchors.verticalCenter: parent.verticalCenter
                iconWidth: 20
                iconHeight: 20
                opacity: fontChoice.chosen ? 1 : 0
                source: Qt.resolvedUrl("assets/icons/fontawesome/solid/check.svg")
                iconColor: AppConstants.indicatorOnColor
            }
            }
        }

        NavFocusFrame {}
    }

    DropdownMenuItem {
        visible: fontSettingsPage.shownFamilies.length === 0
        Layout.fillHeight: true

        StyledText {
            font.pixelSize: AppConstants.fontSize(16)
            color: AppConstants.mutedIconColor
            text: "No matching fonts"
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
        opacity: ShellSettings.fontFamily !== ShellSettings.defaultFontFamily || ShellSettings.fontWeight !== 400 || ShellSettings.fontScale !== 1 ? 1 : 0.4
        iconNames: ["rotate-left"]
        text: `Reset to ${ShellSettings.defaultFontFamily}, regular, 100%`
        textPixelSize: 17
        action: () => ShellSettings.resetFont()
    }
}
