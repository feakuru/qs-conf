import QtQuick
import QtQuick.Layouts

Rectangle {
    id: dropdownItem
    Layout.minimumHeight: 42
    Layout.fillWidth: true
    // `pressed` matters on touch screens, where hovering never happens and
    // therefore gives no feedback at all. `settingsHighlighted` is used by
    // lists that keep focus themselves (the font list) to mark their current
    // row.
    color: dropdownItemHover.hovered || dropdownItemMouseArea.pressed || dropdownItem.settingsHighlighted ? AppConstants.focusedSolidBgColor : "transparent"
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
    // Standard keyboard focus in SettingsWindow (see SettingsKeyboard). Only
    // active there; in menus the rows keep their MenuNavigation behaviour.
    property bool settingsKeyboardItem: true
    // Whether the row takes part in arrow-key movement among its siblings
    // (tabs, sidebar categories).
    property bool settingsGroupNavigation: false
    // A row whose Left/Right keys change a value instead of moving the focus
    // (SliderMenuItem). Called with -1 or +1, or null when not a value row.
    property var settingsAdjust: null
    // A row with a direct action that should also be reachable by key hints,
    // even when it has no `action`.
    readonly property bool settingsFocusable: settingsKeyboardItem && SettingsKeyboard.isSettingsItem(dropdownItem) && navigable
    // Set by lists that handle the keyboard themselves (see FontSettingsPage)
    // to mark their current row.
    property bool settingsHighlighted: false
    // What a mouse click focuses, if not this row (e.g. the font list) and an
    // optional callback to run on click.
    property var settingsClickFocus: null
    property var settingsClicked: null
    // Rows below the first one get a separator above them.
    property bool showSeparator: y > 0
    activeFocusOnTab: dropdownItem.settingsFocusable

    onActiveFocusChanged: {
        if (activeFocus) {
            SettingsKeyboard.scrollIntoView(dropdownItem);
        }
    }

    Keys.onPressed: event => dropdownItem.handleSettingsKey(event)

    function handleSettingsKey(event) {
        if (!dropdownItem.activeFocus || !dropdownItem.settingsFocusable) {
            return;
        }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            event.accepted = true;
            if (dropdownItem.action !== null) {
                dropdownItem.action();
                if (SettingsKeyboard.labelsShown) {
                    Qt.callLater(() => {
                        if (SettingsKeyboard.active) {
                            SettingsKeyboard.refresh();
                        }
                    });
                }
            }
            return;
        }
        if (dropdownItem.settingsAdjust !== null && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
            event.accepted = true;
            dropdownItem.settingsAdjust(event.key === Qt.Key_Left ? -1 : 1);
            return;
        }
        if (dropdownItem.settingsGroupNavigation && (event.key === Qt.Key_Left || event.key === Qt.Key_Right || event.key === Qt.Key_Up || event.key === Qt.Key_Down)) {
            if (SettingsKeyboard.moveInGroup(dropdownItem, event.key)) {
                event.accepted = true;
            }
        }
    }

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
            if (dropdownItem.settingsClickFocus) {
                dropdownItem.settingsClickFocus.forceActiveFocus(Qt.MouseFocusReason);
            } else if (dropdownItem.settingsFocusable) {
                dropdownItem.forceActiveFocus(Qt.MouseFocusReason);
            }
            if (dropdownItem.settingsClicked) {
                dropdownItem.settingsClicked();
            }
            dropdownItem.action(evt);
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
