import QtQuick
import QtQuick.Layouts

// One direction of an interface's speed limit (NetLimitsSection): a switch
// turning the limit on or off and, while on, a slider over preset rates.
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
    // [{bytes, text}], ascending.
    property var presets: []
    // The preset that turning the limit on applies: 10 MiB/s at first, then
    // the last one chosen.
    property int chosenIndex: direction.nearestIndex(10 * 1048576)
    // The slider's position not applied yet, or -1.
    property int pendingIndex: -1

    signal rateRequested(var rate)

    readonly property bool limited: rate !== null
    readonly property bool changeable: available && !foreign

    // The preset nearest to `rate` on a log scale, e.g. for a limit set
    // elsewhere.
    function nearestIndex(rate) {
        let best = 0;
        for (let i = 1; i < direction.presets.length; i++) {
            if (Math.abs(Math.log(direction.presets[i].bytes / rate)) < Math.abs(Math.log(direction.presets[best].bytes / rate))) {
                best = i;
            }
        }
        return best;
    }

    function dropPending() {
        applyTimer.stop();
        direction.pendingIndex = -1;
    }

    function applyPending() {
        let index = direction.pendingIndex;
        direction.dropPending();
        if (index >= 0 && direction.limited && direction.presets[index].bytes !== direction.rate) {
            direction.rateRequested(direction.presets[index].bytes);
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
                direction.chosenIndex = direction.nearestIndex(direction.rate);
                direction.rateRequested(null);
            } else {
                direction.rateRequested(direction.presets[direction.chosenIndex].bytes);
            }
        }
    }

    SliderMenuItem {
        id: slider
        visible: direction.limited
        iconName: direction.iconName
        from: 0
        to: direction.presets.length - 1
        step: 1
        value: direction.limited ? direction.nearestIndex(direction.rate) : direction.chosenIndex
        available: direction.changeable
        // The daemon's text for the current limit (which may lie between
        // presets), a preset's while another one is chosen.
        text: slider.shownValue === slider.value && direction.rateText !== "" ? direction.rateText : (direction.presets[slider.shownValue]?.text ?? "")
        onMoved: value => {
            direction.chosenIndex = value;
            direction.pendingIndex = value;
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
