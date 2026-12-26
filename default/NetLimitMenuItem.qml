import QtQuick

// An interface's row in the network menu's speed limits (NetLimitsSection):
// its name, muted tags (e.g. "[active, remembered]") and its limits. Marked
// while `selected` (its editor is shown below the rows). While it has a
// limit, a button runs `clearAction`, faded while not `clearEnabled`.
UsageMenuItem {
    id: limitItem

    property bool selected: false
    property bool canClear: false
    property bool clearEnabled: true
    property var clearAction: () => {}

    // Interface names can be long, and their end tells them apart: the menu
    // widens to fit them, and only elides them if they don't fit on the screen.
    labelElide: Text.ElideMiddle
    fitsLabel: true
    // Rates have at most two integer digits (see NetLimitsSection.formatRate).
    valueTextWidest: "↓ 99.99 MiB/s · ↑ 99.99 MiB/s"
    labelColor: selected ? AppConstants.indicatorOnColor : AppConstants.styledTextColor
    valueRightMargin: clearButton.visible ? clearButton.width + 12 : 12

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: 6
        anchors.bottomMargin: 6
        width: 3
        radius: 1.5
        visible: limitItem.selected
        color: AppConstants.indicatorOnColor
    }

    WindowActionButton {
        id: clearButton
        visible: limitItem.canClear
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        iconName: "xmark"
        activeIconColor: AppConstants.dangerColor
        enabledAction: limitItem.clearEnabled
        action: () => limitItem.clearAction()
    }
}
