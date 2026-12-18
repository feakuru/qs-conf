import QtQuick

// A category in SettingsWindow's sidebar: a Font Awesome icon and a label,
// marked with a bar on its left while `selected`.
DropdownMenuItem {
    id: settingsCategoryItem

    property string iconName: ""
    property string text: ""
    property bool selected: false

    // Fixed so sections with one- and two-line labels stay equal in height.
    implicitHeight: 52
    showSeparator: false
    // Sections are switched with Alt+Up/Down (or the mouse), not Tab/key hints.
    settingsKeyboardItem: false

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: 8
        anchors.bottomMargin: 8
        width: 4
        radius: 2
        visible: settingsCategoryItem.selected
        color: AppConstants.indicatorOnColor
    }

    RecoloredIcon {
        id: categoryIcon
        anchors.left: parent.left
        anchors.leftMargin: 20
        anchors.verticalCenter: parent.verticalCenter
        iconWidth: 20
        iconHeight: 20
        source: Qt.resolvedUrl(`assets/icons/fontawesome/solid/${settingsCategoryItem.iconName}.svg`)
        iconColor: settingsCategoryItem.selected ? AppConstants.indicatorOnColor : AppConstants.iconColor
    }

    StyledText {
        anchors.centerIn: undefined
        anchors.left: categoryIcon.right
        anchors.right: parent.right
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignLeft
        font.pixelSize: AppConstants.fontSize(17)
        elide: Text.ElideRight
        bold: settingsCategoryItem.selected
        text: settingsCategoryItem.text
    }
}
