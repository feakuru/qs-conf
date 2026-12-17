import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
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

    // A tiled window covers the wallpaper behind the bar; blur it so the bar's
    // content doesn't sit on a cluttered background. Floating windows and the
    // wallpaper are left unblurred.
    readonly property var activeWorkspace: {
        // Read for the dependency: the monitor may not exist yet.
        void Hyprland.monitors.values;
        let monitor = Hyprland.monitorFor(bar.screen);
        return monitor && monitor.activeWorkspace ? monitor.activeWorkspace : Hyprland.focusedWorkspace;
    }
    readonly property bool hasTiledWindow: {
        let toplevels = activeWorkspace && activeWorkspace.toplevels ? activeWorkspace.toplevels.values : [];
        return toplevels.some(toplevel => !(toplevel.lastIpcObject && toplevel.lastIpcObject.floating === true));
    }

    // Hyprland's layer rule for this namespace blurs pixels above
    // ignore_alpha: transparent pixels (over the wallpaper) are not blurred.
    WlrLayershell.namespace: "quickshell-bar"
    surfaceFormat.opaque: false
    color: hasTiledWindow ? AppConstants.barColor : "transparent"

    RowLayout {
        id: barLayout
        anchors.fill: parent
        spacing: 0
    }
}
