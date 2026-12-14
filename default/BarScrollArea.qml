import QtQuick
import Qt5Compat.GraphicalEffects

// A horizontally draggable strip for bar widgets with more items than fit (the
// workspaces and the window list). Its users know where their items are and
// pass their edges (in content coordinates) to reveal() and scrollByItems().
//
// A side with more content beyond it fades out and shows a chevron, or, while
// the bar hints are shown (see DropdownHints), the key that scrolls that way.
Item {
    id: barScrollArea

    default property alias content: barScrollFlickable.flickableData
    property alias contentWidth: barScrollFlickable.contentWidth
    // The keys that scroll to the left and to the right.
    property string leftHintKey: ""
    property string rightHintKey: ""

    readonly property real maxContentX: Math.max(0, contentWidth - width)
    readonly property bool canScrollLeft: barScrollFlickable.contentX > 0.5
    readonly property bool canScrollRight: barScrollFlickable.contentX < maxContentX - 0.5
    // At a side that can be scrolled to, the content is hidden under the
    // chevron (`edgeWidth`) and fades in over `fadeWidth` next to it; items
    // count as in view only past both (`edgeInset`).
    readonly property real edgeWidth: 28
    readonly property real fadeWidth: 12
    readonly property real edgeInset: edgeWidth + fadeWidth

    // E.g. the strip got wider or its content narrower.
    onMaxContentXChanged: {
        if (barScrollFlickable.contentX > maxContentX) {
            barScrollFlickable.contentX = maxContentX;
        }
    }

    function scrollTo(x) {
        barScrollFlickable.cancelFlick();
        barScrollFlickable.contentX = barScrollArea.clampedContentX(x);
    }

    function clampedContentX(x) {
        return Math.max(0, Math.min(x, barScrollArea.maxContentX));
    }

    // Where the part of the strip that is clear of the edges starts and ends
    // with the content scrolled to `x`. At the very start or end of the
    // content there is no edge on that side.
    function clearLeft(x) {
        return x + (x > 0.5 ? barScrollArea.edgeInset : 0);
    }

    function clearRight(x) {
        return x + barScrollArea.width - (x < barScrollArea.maxContentX - 0.5 ? barScrollArea.edgeInset : 0);
    }

    // Scrolls as little as needed to show everything from `left` to `right`
    // clear of the edges; the left side wins if there isn't room for all of
    // it.
    function reveal(left, right) {
        let x = barScrollFlickable.contentX;
        if (right > barScrollArea.clearRight(x)) {
            x = barScrollArea.clampedContentX(right + barScrollArea.edgeInset - barScrollArea.width);
        }
        if (left < barScrollArea.clearLeft(x)) {
            x = barScrollArea.clampedContentX(left - barScrollArea.edgeInset);
        }
        if (x !== barScrollFlickable.contentX) {
            barScrollArea.scrollTo(x);
        }
    }

    // Scrolls by `steps` items (negative: to the left), so that an item starts
    // right next to the left edge. `lefts` are the items' left edges, left to
    // right. An item that is cut off (or under the edge) at the left counts as
    // one step.
    function scrollByItems(lefts, steps) {
        if (lefts.length === 0 || steps === 0) {
            return;
        }
        // The first item that starts in view.
        let clearLeft = barScrollArea.clearLeft(barScrollFlickable.contentX);
        let first = lefts.findIndex(left => left >= clearLeft - 0.5);
        if (first < 0) {
            first = lefts.length;
        }
        let target = Math.max(0, Math.min(first + steps, lefts.length - 1));
        // Items that start within the edge's width of the strip's start
        // wouldn't move it to the right at all.
        while (steps > 0 && target < lefts.length - 1 && lefts[target] - barScrollArea.edgeInset <= barScrollFlickable.contentX + 0.5) {
            target++;
        }
        barScrollArea.scrollTo(target === 0 ? 0 : lefts[target] - barScrollArea.edgeInset);
    }

    Flickable {
        id: barScrollFlickable
        anchors.fill: parent
        clip: true
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        contentHeight: height

        layer.enabled: barScrollArea.canScrollLeft || barScrollArea.canScrollRight
        layer.effect: OpacityMask {
            maskSource: barScrollFadeMask
        }
    }

    // Opaque except for the sides that can be scrolled to: there the content
    // is hidden under the chevron, and fades in next to it.
    Rectangle {
        id: barScrollFadeMask
        anchors.fill: parent
        visible: false

        readonly property real edgeFraction: width > 0 ? Math.min(0.5, barScrollArea.edgeWidth / width) : 0
        readonly property real insetFraction: width > 0 ? Math.min(0.5, barScrollArea.edgeInset / width) : 0

        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop {
                position: barScrollFadeMask.edgeFraction
                color: barScrollArea.canScrollLeft ? "transparent" : "black"
            }
            GradientStop {
                position: barScrollFadeMask.insetFraction
                color: "black"
            }
            GradientStop {
                position: 1 - barScrollFadeMask.insetFraction
                color: "black"
            }
            GradientStop {
                position: 1 - barScrollFadeMask.edgeFraction
                color: barScrollArea.canScrollRight ? "transparent" : "black"
            }
        }
    }

    BarScrollEdge {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: barScrollArea.edgeWidth
        visible: barScrollArea.canScrollLeft
        iconName: "angle-left"
        hintKey: barScrollArea.leftHintKey
    }

    BarScrollEdge {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: barScrollArea.edgeWidth
        visible: barScrollArea.canScrollRight
        iconName: "angle-right"
        hintKey: barScrollArea.rightHintKey
    }
}
