import QtQuick

// The MouseArea of a bar item. The item's hover colour follows `highlighted`,
// which ends when the mouse leaves or stays idle (see HoverTimeout), while
// `containsMouse` stays set for as long as the mouse is over the item.
MouseArea {
    id: barMouseArea

    readonly property alias highlighted: hoverTimeout.highlighted

    function noteActivity() {
        hoverTimeout.noteActivity();
    }

    hoverEnabled: true
    onPositionChanged: mouse => hoverTimeout.notePosition(barMouseArea.mapToItem(null, mouse.x, mouse.y))
    onPressed: hoverTimeout.noteActivity()
    onReleased: hoverTimeout.noteActivity()

    HoverTimeout {
        id: hoverTimeout
        hovered: barMouseArea.containsMouse
    }
}
