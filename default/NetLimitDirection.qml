import QtQuick
import QtQuick.Layouts

// One direction of an interface's speed limit (NetLimitsSection): a switch
// turning the limit on or off and, while on, a slider in whole MiB/s with
// buttons for steps of 1 and 5.
// Changes are only reported through `rateRequested` (bytes/s, or null for no
// limit): the switch's at once, the slider's when it's released or shortly
// after the last step of its buttons or the wheel, since each change runs
// the daemon's privileged helper.
ColumnLayout {
    id: direction

    // "download" or "upload".
    property string label: ""
    property string iconName: ""
    property string navKey: ""
    // What is being edited (the interface): a slider change that is still
    // waiting is dropped when it changes, so it doesn't go to another one.
    property string subject: ""
    // Bytes/s, or null for no limit, and the daemon's text for it.
    property var rate: null
    property string rateText: ""
    // Shaped by someone else's qdisc: the daemon won't limit it.
    property bool foreign: false
    property bool available: true
    // The MiB/s that turning the limit on applies: 10 at first, then the
    // last one chosen.
    property int chosenValue: 10
    // The slider's position not applied yet, or -1.
    property int pendingValue: -1

    signal rateRequested(var rate)

    readonly property int bytesPerUnit: 1048576
    readonly property bool limited: rate !== null
    readonly property bool changeable: available && !foreign
    // The limit in whole MiB/s, rounded down: one set elsewhere may lie
    // between them, or outside the slider's range (0 is less than 1 MiB/s).
    readonly property int rateValue: limited ? Math.floor(rate / bytesPerUnit) : chosenValue

    function dropPending() {
        applyTimer.stop();
        direction.pendingValue = -1;
    }

    function applyPending() {
        let value = direction.pendingValue;
        direction.dropPending();
        if (value >= 0 && direction.limited && value * direction.bytesPerUnit !== direction.rate) {
            direction.rateRequested(value * direction.bytesPerUnit);
        }
    }

    onSubjectChanged: direction.dropPending()

    Layout.fillWidth: true
    spacing: 0

    ToggleMenuItem {
        text: direction.foreign ? `Can't limit ${direction.label}: another program shapes it` : `Limit ${direction.label}`
        checked: direction.limited
        available: direction.changeable
        navKey: direction.navKey
        toggle: () => {
            direction.dropPending();
            if (direction.limited) {
                direction.chosenValue = Math.min(Math.max(direction.rateValue, slider.from), slider.to);
                direction.rateRequested(null);
            } else {
                direction.rateRequested(direction.chosenValue * direction.bytesPerUnit);
            }
        }
    }

    SliderMenuItem {
        id: slider
        visible: direction.limited
        iconName: direction.iconName
        from: 1
        to: 100
        step: 1
        largeStep: 5
        value: direction.rateValue
        available: direction.changeable
        // The daemon's text for a current limit that isn't in whole MiB/s.
        text: slider.shownValue === slider.value && direction.limited && direction.rate % direction.bytesPerUnit !== 0 ? direction.rateText : `${slider.shownValue} MiB/s`
        onMoved: value => {
            direction.chosenValue = value;
            direction.pendingValue = value;
            if (!slider.dragging) {
                applyTimer.restart();
            }
        }
        onDraggingChanged: {
            if (!slider.dragging) {
                direction.applyPending();
            }
        }
    }

    Timer {
        id: applyTimer
        interval: 400
        onTriggered: direction.applyPending()
    }
}
