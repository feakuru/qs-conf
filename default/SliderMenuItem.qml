import QtQuick

// A level row: "[-]  icon text  [+]", with a bar between the buttons showing
// `value` between `from` and `to`. The buttons and the scroll wheel step it;
// clicking or dragging on the bar sets it directly. Every change is reported
// through `moved`; the owner applies it and feeds the new level back into
// `value`. While not `available`, it is faded and can't be changed.
// With a `largeStep`, a second pair of buttons outside the first steps by
// that, and all four show their step instead of an icon.
DropdownMenuItem {
    id: sliderItem

    // The level from its source, e.g. a daemon topic.
    property int value: 0
    property int from: 0
    property int to: 100
    property int step: 5
    // 0 for no second pair of buttons.
    property int largeStep: 0
    readonly property bool hasLargeStep: largeStep > 0
    property string iconName: ""
    property string text: `${sliderItem.shownValue}%`
    property bool available: true
    property color barColor: AppConstants.indicatorBarColor
    readonly property bool dragging: barMouseArea.pressed

    signal moved(int value)

    // What the row shows: the requested level until the source catches up,
    // and not an older level from the source while the bar is dragged.
    property int shownValue: 0

    // In SettingsWindow the row itself is the focus stop; the +/- buttons are
    // clickable only (see DropdownMenuItem's settings keyboard properties).
    navigable: sliderItem.available && sliderItem.enabled
    settingsAdjust: direction => {
        sliderItem.setValue(sliderItem.shownValue + direction * sliderItem.step);
    }

    function setValue(newValue) {
        if (!sliderItem.available) {
            return;
        }
        let clamped = Math.round(Math.min(Math.max(newValue, sliderItem.from), sliderItem.to));
        if (clamped === sliderItem.shownValue) {
            return;
        }
        sliderItem.shownValue = clamped;
        sliderItem.moved(clamped);
    }

    function setFromBar(x) {
        sliderItem.setValue(sliderItem.from + x / barArea.width * (sliderItem.to - sliderItem.from));
    }

    onValueChanged: {
        if (!sliderItem.dragging) {
            sliderItem.shownValue = sliderItem.value;
        }
    }
    Component.onCompleted: sliderItem.shownValue = sliderItem.value

    // Scroll distance not yet turned into steps; touchpads scroll in small
    // increments, a mouse wheel in notches of 120.
    property real pendingScroll: 0

    opacity: available ? 1 : 0.4

    WindowActionButton {
        id: largeDecreaseButton
        visible: sliderItem.hasLargeStep
        anchors.left: parent.left
        anchors.leftMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        text: `-${sliderItem.largeStep}`
        settingsKeyboardItem: false
        enabledAction: decreaseButton.enabledAction
        action: sliderItem.hasLargeStep ? () => {
            sliderItem.forceActiveFocus(Qt.MouseFocusReason);
            sliderItem.setValue(sliderItem.shownValue - sliderItem.largeStep);
        } : null
    }

    WindowActionButton {
        id: decreaseButton
        anchors.left: sliderItem.hasLargeStep ? largeDecreaseButton.right : parent.left
        anchors.leftMargin: sliderItem.hasLargeStep ? 2 : 6
        anchors.verticalCenter: parent.verticalCenter
        iconName: sliderItem.hasLargeStep ? "" : "minus"
        text: sliderItem.hasLargeStep ? `-${sliderItem.step}` : ""
        settingsKeyboardItem: false
        enabledAction: sliderItem.available && sliderItem.shownValue > sliderItem.from
        action: () => {
            sliderItem.forceActiveFocus(Qt.MouseFocusReason);
            sliderItem.setValue(sliderItem.shownValue - sliderItem.step);
        }
    }

    Item {
        id: barArea
        anchors.left: decreaseButton.right
        anchors.leftMargin: 6
        anchors.right: increaseButton.left
        anchors.rightMargin: 6
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.topMargin: 1
        anchors.bottomMargin: 1

        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            // The source's level may lie outside the range.
            width: sliderItem.to > sliderItem.from ? parent.width * Math.min(Math.max((sliderItem.shownValue - sliderItem.from) / (sliderItem.to - sliderItem.from), 0), 1) : 0
            color: sliderItem.barColor

            Behavior on width {
                enabled: !sliderItem.dragging
                NumberAnimation {
                    duration: 150
                }
            }
        }

        MouseArea {
            id: barMouseArea
            anchors.fill: parent
            preventStealing: true
            onPressed: mouse => {
                sliderItem.forceActiveFocus(Qt.MouseFocusReason);
                sliderItem.setFromBar(mouse.x);
            }
            onPositionChanged: mouse => sliderItem.setFromBar(mouse.x)
            // Shows the source's level again if it differs from the dragged one.
            onReleased: Qt.callLater(() => {
                if (!sliderItem.dragging) {
                    sliderItem.shownValue = sliderItem.value;
                }
            })
        }
    }

    Row {
        anchors.centerIn: parent
        spacing: 8

        RecoloredIcon {
            anchors.verticalCenter: parent.verticalCenter
            visible: sliderItem.iconName !== ""
            iconWidth: 22
            iconHeight: 22
            source: sliderItem.iconName === "" ? "" : Qt.resolvedUrl(`assets/icons/fontawesome/solid/${sliderItem.iconName}.svg`)
            iconColor: AppConstants.iconColor
        }

        StyledText {
            anchors.centerIn: undefined
            anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: AppConstants.fontSize(18)
            text: sliderItem.text
        }
    }

    WindowActionButton {
        id: increaseButton
        anchors.right: sliderItem.hasLargeStep ? largeIncreaseButton.left : parent.right
        anchors.rightMargin: sliderItem.hasLargeStep ? 2 : 6
        anchors.verticalCenter: parent.verticalCenter
        iconName: sliderItem.hasLargeStep ? "" : "plus"
        text: sliderItem.hasLargeStep ? `+${sliderItem.step}` : ""
        settingsKeyboardItem: false
        enabledAction: sliderItem.available && sliderItem.shownValue < sliderItem.to
        action: () => {
            sliderItem.forceActiveFocus(Qt.MouseFocusReason);
            sliderItem.setValue(sliderItem.shownValue + sliderItem.step);
        }
    }

    WindowActionButton {
        id: largeIncreaseButton
        visible: sliderItem.hasLargeStep
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        text: `+${sliderItem.largeStep}`
        settingsKeyboardItem: false
        enabledAction: increaseButton.enabledAction
        action: sliderItem.hasLargeStep ? () => {
            sliderItem.forceActiveFocus(Qt.MouseFocusReason);
            sliderItem.setValue(sliderItem.shownValue + sliderItem.largeStep);
        } : null
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            sliderItem.pendingScroll += event.angleDelta.y;
            let steps = Math.trunc(sliderItem.pendingScroll / 120);
            if (steps !== 0) {
                sliderItem.pendingScroll -= steps * 120;
                sliderItem.setValue(sliderItem.shownValue + steps * sliderItem.step);
            }
        }
    }
}
