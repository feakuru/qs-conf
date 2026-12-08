import QtQuick
import QtQuick.Layouts

Rectangle {
    id: dropdownItem
    Layout.minimumHeight: 42
    Layout.fillWidth: true
    // `pressed` matters on touch screens, where hovering never happens and
    // therefore gives no feedback at all.
    color: dropdownItemHover.hovered || dropdownItemMouseArea.pressed ? AppConstants.focusedSolidBgColor : "transparent"
    // null for display-only rows: they have no action and are skipped by
    // keyboard navigation (see MenuNavigation.qml).
    property var action: null
    // Whether the row has an action at all, even while disabled. Keys are
    // assigned from this, so that enablement changing doesn't move the letters.
    readonly property bool actionable: action !== null
    // Whether the keyboard can reach this row, and its letter mnemonic ("" if
    // it has no fixed one; an auto-assigned letter activates it instead).
    property bool navigable: actionable && enabled
    property string navKey: ""
    // Rows below the first one get a separator above them.
    property bool showSeparator: y > 0

    Separator {
        vertical: false
        thickness: 1
        visible: dropdownItem.showSeparator
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 10
        anchors.rightMargin: 10
    }

    // Hover is tracked with a HoverHandler rather than MouseArea.hoverEnabled:
    // a hover-enabled MouseArea accepts hover events, which stops them from
    // reaching the menu's own HoverHandler (see DropdownMenu.qml).
    HoverHandler {
        id: dropdownItemHover
    }

    MouseArea {
        id: dropdownItemMouseArea
        anchors.fill: parent
        enabled: dropdownItem.action !== null
        onClicked: evt => {
            dropdownItem.action(evt);
        }
    }

    NavFocusFrame {}
}
