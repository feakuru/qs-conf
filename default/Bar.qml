import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

// A full-width panel along the top or bottom edge of the screen. Children are
// laid out left to right at their implicit width; give one of them
// `Layout.fillWidth: true` to take up the remaining space.
PanelWindow {
    id: bar
    property bool atBottom: false
    default property alias content: barLayout.data

    anchors {
        top: !bar.atBottom
        bottom: bar.atBottom
        left: true
        right: true
    }
    implicitHeight: AppConstants.barHeight

    // Hyprland's layer rule for this namespace blurs what's behind the bar.
    WlrLayershell.namespace: "quickshell-bar"
    surfaceFormat.opaque: false
    color: "transparent"

    // Tint and blur, both fading out towards the inner edge.
    ShaderEffect {
        anchors.fill: parent
        readonly property color edgeColor: AppConstants.barEdgeColor
        property vector3d edgeRgb: Qt.vector3d(edgeColor.r, edgeColor.g, edgeColor.b)
        property real edgeAlpha: edgeColor.a
        property real shadeAlpha: AppConstants.barEdgeShadeAlpha
        property real blurThreshold: AppConstants.barBlurAlphaThreshold
        property real atBottom: bar.atBottom ? 1 : 0
        fragmentShader: Qt.resolvedUrl("assets/shaders/BarBackground.frag.qsb")
    }

    RowLayout {
        id: barLayout
        anchors.fill: parent
        spacing: 0
    }
}
