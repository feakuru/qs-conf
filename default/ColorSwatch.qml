import QtQuick

// A sample of `color`, over a checkerboard so that its opacity shows.
Item {
    id: colorSwatch

    property color color: "transparent"
    readonly property int cellSize: 8

    // Set for swatches that can be clicked/activated (the presets in
    // ColorEditor); null for samples that are just shown.
    property var action: null
    readonly property bool actionable: action !== null
    property string navKey: ""
    property bool settingsKeyboardItem: true
    readonly property bool settingsFocusable: settingsKeyboardItem && SettingsKeyboard.isSettingsItem(colorSwatch) && actionable && enabled
    activeFocusOnTab: colorSwatch.settingsFocusable

    onActiveFocusChanged: {
        if (activeFocus) {
            SettingsKeyboard.scrollIntoView(colorSwatch);
        }
    }

    Keys.onPressed: event => {
        if (!colorSwatch.activeFocus || !colorSwatch.settingsFocusable) {
            return;
        }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            event.accepted = true;
            colorSwatch.action();
            if (SettingsKeyboard.labelsShown) {
                Qt.callLater(() => {
                    if (SettingsKeyboard.active) {
                        SettingsKeyboard.refresh();
                    }
                });
            }
        }
    }

    clip: true

    Rectangle {
        anchors.fill: parent
        color: "#FFFFFF"
    }

    Grid {
        id: checkerboard
        columns: Math.ceil(colorSwatch.width / colorSwatch.cellSize)

        Repeater {
            model: checkerboard.columns * Math.ceil(colorSwatch.height / colorSwatch.cellSize)
            delegate: Rectangle {
                required property int index

                width: colorSwatch.cellSize
                height: colorSwatch.cellSize
                color: (index % checkerboard.columns + Math.floor(index / checkerboard.columns)) % 2 === 0 ? "#FFFFFF" : "#BDBDBD"
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: colorSwatch.color
        border.width: 1
        border.color: AppConstants.indicatorBorderColor
    }

    MouseArea {
        anchors.fill: parent
        enabled: colorSwatch.action !== null
        onClicked: evt => {
            if (colorSwatch.settingsFocusable) {
                colorSwatch.forceActiveFocus(Qt.MouseFocusReason);
            }
            colorSwatch.action(evt);
            if (SettingsKeyboard.labelsShown) {
                Qt.callLater(() => {
                    if (SettingsKeyboard.active) {
                        SettingsKeyboard.refresh();
                    }
                });
            }
        }
    }

    NavFocusFrame {}
}
