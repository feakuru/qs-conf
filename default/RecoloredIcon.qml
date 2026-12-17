import QtQuick
import QtQuick.Effects
import Quickshell.Widgets

// A monochrome icon, tinted with `iconColor` with an optional small badge and a
// tight silhouette shadow. MultiEffect does both the tint and the shadow in one
// pass; the old glow/outline/drop-shadow stack used several extra layers per icon.
Item {
    id: recoloredIcon

    property alias source: originalIcon.source
    property alias iconWidth: originalIcon.width
    property alias iconHeight: originalIcon.height
    property color iconColor: AppConstants.iconColor
    property alias badgeSource: badgeIcon.source

    implicitWidth: originalIcon.width
    implicitHeight: originalIcon.height

    // At least room for the badge; the layer effect is clipped to this item,
    // so the margin also covers the shadow's offset and blur.
    readonly property int shapeMargin: Math.max(6, Math.ceil(AppConstants.iconShadowOffset + AppConstants.iconShadowRadius))

    Item {
        id: iconShape
        anchors.centerIn: parent
        width: originalIcon.width + 2 * recoloredIcon.shapeMargin
        height: originalIcon.height + 2 * recoloredIcon.shapeMargin

        layer.enabled: true
        layer.effect: MultiEffect {
            // The SVGs render black (currentColor); brighten to white first,
            // then colorize to the requested tint.
            brightness: 1
            colorization: 1
            colorizationColor: recoloredIcon.iconColor
            shadowEnabled: true
            shadowColor: AppConstants.iconShadowColor
            shadowOpacity: 1
            shadowBlur: 0.8
            blurMax: Math.max(2, Math.round(AppConstants.iconShadowRadius))
            shadowHorizontalOffset: AppConstants.iconShadowOffset
            shadowVerticalOffset: AppConstants.iconShadowOffset
        }

        IconImage {
            id: originalIcon
            anchors.centerIn: parent
        }

        IconImage {
            id: badgeIcon
            visible: source.toString().length > 0
            anchors.left: originalIcon.left
            anchors.bottom: originalIcon.bottom
            anchors.leftMargin: -3
            anchors.bottomMargin: -3
            width: originalIcon.width / 2
            height: originalIcon.height / 2
        }
    }
}
