import QtQuick

// One side of a BarScrollArea that can be scrolled to: a chevron, or the key
// that scrolls that way while the bar hints are shown. Takes no input, so the
// content under it can still be clicked and dragged.
Item {
    id: barScrollEdge

    property string iconName: ""
    property string hintKey: ""

    RecoloredIcon {
        anchors.centerIn: parent
        visible: !barScrollEdgeHint.visible
        iconWidth: 14
        iconHeight: 14
        source: Qt.resolvedUrl(`assets/icons/fontawesome/solid/${barScrollEdge.iconName}.svg`)
        iconColor: AppConstants.styledTextColor
    }

    // Like the bar hints of DropdownMenu.
    Rectangle {
        id: barScrollEdgeHint
        anchors.centerIn: parent
        visible: Dropdowns.barHintsShown && barScrollEdge.hintKey !== ""
        width: Math.max(height, barScrollEdgeHintText.implicitWidth + 10)
        height: barScrollEdgeHintText.implicitHeight + 4
        radius: 4
        color: AppConstants.solidBgColor
        border.width: 2
        border.color: AppConstants.indicatorOnColor

        StyledText {
            id: barScrollEdgeHintText
            font.pixelSize: AppConstants.fontSize(18)
            bold: true
            text: barScrollEdge.hintKey
        }
    }
}
