import QtQuick

// Decides whether a hovered bar item shows its hover colour: `highlighted` is
// set while the item is `hovered`, until the mouse has been idle for a while.
// The owner binds `hovered` and reports activity.
Timer {
    id: hoverTimeout

    property bool hovered: false
    property bool highlighted: false
    property point lastPosition

    interval: AppConstants.barHoverTimeout

    function noteActivity() {
        if (hoverTimeout.hovered) {
            hoverTimeout.highlighted = true;
            hoverTimeout.restart();
        }
    }

    // Takes window coordinates. Qt repeats hover events for a still cursor
    // whenever the window's content changes, so only real movement counts.
    function notePosition(position) {
        if (Math.abs(position.x - hoverTimeout.lastPosition.x) < 0.5 && Math.abs(position.y - hoverTimeout.lastPosition.y) < 0.5) {
            return;
        }
        hoverTimeout.lastPosition = position;
        hoverTimeout.noteActivity();
    }

    onHoveredChanged: {
        if (hoverTimeout.hovered) {
            hoverTimeout.noteActivity();
        } else {
            hoverTimeout.stop();
            hoverTimeout.highlighted = false;
        }
    }

    onTriggered: hoverTimeout.highlighted = false
}
