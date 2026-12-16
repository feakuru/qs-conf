import QtQuick

// The keyboard focus ring and the item's key label while the labels are shown
// (see MenuNavigation.qml). DropdownMenuItem and WindowActionButton add one as
// their last child; it fills them, takes no input and draws above their content.
Item {
    id: navFocusFrame

    // The item this frames.
    readonly property var target: navFocusFrame.parent
    // Only items that can be activated now show their letter; a disabled item
    // keeps its key (and gets the label back when it's enabled again).
    readonly property int labelIndex: Dropdowns.navLabelsShown && navFocusFrame.target !== null && navFocusFrame.target.navigable === true ? Dropdowns.navLabelItems.indexOf(navFocusFrame.target) : -1

    anchors.fill: parent
    z: 100

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: navFocusFrame.target ? Math.max((navFocusFrame.target.radius ?? 0) - 1, 0) : 0
        color: "transparent"
        border.width: 2
        border.color: AppConstants.indicatorOnColor
        visible: navFocusFrame.target !== null && Dropdowns.navFocusItem === navFocusFrame.target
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
        visible: navFocusFrame.labelIndex >= 0

        StyledText {
            id: keyBadgeText
            anchors.centerIn: parent
            font.pixelSize: AppConstants.fontSize(10)
            bold: true
            text: navFocusFrame.labelIndex >= 0 ? Dropdowns.navLabelKeys[navFocusFrame.labelIndex].toUpperCase() : ""
        }
    }
}
