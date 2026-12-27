import QtQuick
import QtQuick.Layouts

Rectangle {
    id: windowActionButton

    property string iconName: ""
    // Shown instead of an icon, e.g. "+5".
    property string text: ""
    property bool highlighted: false
    property bool enabledAction: true
    property color activeIconColor: AppConstants.indicatorOnColor
    // For buttons on a bar: the hover colours go away while the mouse is idle
    // (see HoverTimeout).
    property bool hoverTimesOut: false
    readonly property bool hoverShown: hoverTimesOut ? hoverTimeout.highlighted : windowActionButtonHover.hovered
    // null for buttons that do nothing; they are skipped by keyboard
    // navigation and don't take clicks.
    property var action: null
    // Whether the button has an action at all, even while disabled. Keys are
    // assigned from this, so that enablement changing doesn't move the letters.
    readonly property bool actionable: action !== null
    // Whether the keyboard can reach this button, and its letter mnemonic ("" if
    // it has no fixed one; an auto-assigned letter activates it instead).
    property bool navigable: actionable && enabled && enabledAction
    property string navKey: ""
    // Standard keyboard focus in SettingsWindow (see SettingsKeyboard). Only
    // active there; menus keep their MenuNavigation behaviour.
    property bool settingsKeyboardItem: true
    readonly property bool settingsFocusable: settingsKeyboardItem && SettingsKeyboard.isSettingsItem(windowActionButton) && navigable
    activeFocusOnTab: windowActionButton.settingsFocusable

    onActiveFocusChanged: {
        if (activeFocus) {
            SettingsKeyboard.scrollIntoView(windowActionButton);
        }
    }

    Keys.onPressed: event => {
        if (!windowActionButton.activeFocus || !windowActionButton.settingsFocusable) {
            return;
        }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            event.accepted = true;
            windowActionButton.action();
            if (SettingsKeyboard.labelsShown) {
                Qt.callLater(() => {
                    if (SettingsKeyboard.active) {
                        SettingsKeyboard.refresh();
                    }
                });
            }
        }
    }

    implicitWidth: 30
    implicitHeight: 30
    Layout.alignment: Qt.AlignVCenter

    radius: 5
    border.width: 1
    border.color: windowActionButton.hoverShown && windowActionButton.enabledAction ? AppConstants.indicatorBorderColor : "transparent"
    color: windowActionButton.hoverShown && windowActionButton.enabledAction ? AppConstants.focusedBgColor : "transparent"
    opacity: windowActionButton.enabledAction ? 1.0 : 0.3

    RecoloredIcon {
        anchors.fill: parent
        iconWidth: 16
        iconHeight: 16
        source: windowActionButton.iconName === "" ? "" : Qt.resolvedUrl(`assets/icons/fontawesome/solid/${windowActionButton.iconName}.svg`)
        iconColor: windowActionButton.highlighted || windowActionButton.hoverShown ? windowActionButton.activeIconColor : AppConstants.styledTextColor
    }

    StyledText {
        visible: windowActionButton.text !== ""
        font.pixelSize: AppConstants.fontSize(16)
        color: windowActionButton.highlighted || windowActionButton.hoverShown ? windowActionButton.activeIconColor : AppConstants.styledTextColor
        text: windowActionButton.text
    }

    // A HoverHandler rather than MouseArea.hoverEnabled, so hover still
    // propagates to parents (this button is also used inside dropdown menus,
    // see DropdownMenu.qml).
    HoverHandler {
        id: windowActionButtonHover
        cursorShape: windowActionButton.enabledAction ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPointChanged: {
            if (windowActionButton.hoverTimesOut) {
                hoverTimeout.notePosition(point.scenePosition);
            }
        }
    }

    HoverTimeout {
        id: hoverTimeout
        hovered: windowActionButton.hoverTimesOut && windowActionButtonHover.hovered
    }

    MouseArea {
        id: windowActionButtonMouseArea
        anchors.fill: parent
        enabled: windowActionButton.enabledAction && windowActionButton.action !== null
        onClicked: mouseEvent => {
            if (windowActionButton.settingsFocusable) {
                windowActionButton.forceActiveFocus(Qt.MouseFocusReason);
            }
            windowActionButton.action(mouseEvent);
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
