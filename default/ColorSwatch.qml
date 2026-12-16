import QtQuick

// A sample of `color`, over a checkerboard so that its opacity shows.
Item {
    id: colorSwatch

    property color color: "transparent"
    readonly property int cellSize: 8

    clip: true

    Rectangle {
        anchors.fill: parent
        color: "#FFFFFF"
    }

    Grid {
        id: checkerboard
        columns: Math.ceil(colorSwatch.width / colorSwatch.cellSize)

        Repeater {
            model: checkerboard.columns * Math.ceil(colorSwatch.height / colorSwatch.cellSize)
            delegate: Rectangle {
                required property int index

                width: colorSwatch.cellSize
                height: colorSwatch.cellSize
                color: (index % checkerboard.columns + Math.floor(index / checkerboard.columns)) % 2 === 0 ? "#FFFFFF" : "#BDBDBD"
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: colorSwatch.color
        border.width: 1
        border.color: AppConstants.indicatorBorderColor
    }
}
