import QtQuick

// The keyboard focus ring and the item's key label while the labels are shown:
// during MenuNavigation (see MenuNavigation.qml) and for SettingsWindow's
// standard keyboard focus/key hints (see SettingsKeyboard.qml).
// DropdownMenuItem and WindowActionButton add one as their last child; it
// fills them, takes no input and draws above their content.
Item {
    id: navFocusFrame

    // The item this frames.
    readonly property var target: navFocusFrame.parent
    // Menu label: only items that can be activated now show their letter.
    readonly property int menuLabelIndex: Dropdowns.navLabelsShown && navFocusFrame.target !== null && navFocusFrame.target.navigable === true ? Dropdowns.navLabelItems.indexOf(navFocusFrame.target) : -1
    // Settings label (independent of MenuNavigation's state).
    readonly property int settingsLabelIndex: SettingsKeyboard.labelsShown && navFocusFrame.target !== null && navFocusFrame.target.settingsFocusable === true ? SettingsKeyboard.labelItems.indexOf(navFocusFrame.target) : -1
    readonly property string labelText: {
        if (navFocusFrame.menuLabelIndex >= 0) {
            return Dropdowns.navLabelKeys[navFocusFrame.menuLabelIndex].toUpperCase();
        }
        if (navFocusFrame.settingsLabelIndex >= 0) {
            return SettingsKeyboard.labelKeys[navFocusFrame.settingsLabelIndex].toUpperCase();
        }
        return "";
    }
    readonly property bool settingsFocused: navFocusFrame.target !== null && navFocusFrame.target.settingsFocusable === true && navFocusFrame.target.activeFocus === true

    anchors.fill: parent
    z: 100

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: navFocusFrame.target ? Math.max((navFocusFrame.target.radius ?? 0) - 1, 0) : 0
        color: "transparent"
        border.width: 2
        border.color: AppConstants.indicatorOnColor
        visible: navFocusFrame.target !== null && (Dropdowns.navFocusItem === navFocusFrame.target || navFocusFrame.settingsFocused)
    }

    // Small enough to fit on a 24-30 px button.
    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        width: Math.max(height, keyBadgeText.implicitWidth + 5)
        height: keyBadgeText.implicitHeight + 2
        radius: 3
        color: AppConstants.solidBgColor
        border.width: 1
        border.color: AppConstants.indicatorOnColor
        visible: navFocusFrame.labelText !== ""

        StyledText {
            id: keyBadgeText
            anchors.centerIn: parent
            font.pixelSize: AppConstants.fontSize(10)
            bold: true
            text: navFocusFrame.labelText
        }
    }
}
