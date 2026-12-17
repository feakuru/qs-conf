import QtQuick
import QtQuick.Layouts

// Controls for the shell itself: opens SettingsWindow, and shows whether the
// shell is connected to qs-conf-daemon (see Daemon.qml). While it isn't,
// widgets fed by the daemon keep their "…" placeholders, and the button turns
// red. The menu shows the daemon's version and can ping it.
DropdownMenu {
    id: shellControlsMenu

    // E.g. "pong in 2 ms", after a ping from the menu.
    property string pingResult: ""

    toggleIconSource: Qt.resolvedUrl("assets/icons/fontawesome/solid/sliders.svg")
    toggleIconColor: Daemon.connected ? AppConstants.iconColor : AppConstants.dangerColor
    toggleIconSize: 22

    menuWidth: 400
    opensUpward: true

    onMenuVisibleChanged: shellControlsMenu.pingResult = ""

    SettingsWindow {
        id: settingsWindow
    }

    menuComponent: Component {
        ColumnLayout {
            spacing: 0

            DropdownMenuHeader {
                text: "quickshell"
            }
            IconMenuItem {
                iconNames: ["sliders"]
                text: "Settings"
                textPixelSize: 17
                navKey: "s"
                action: () => {
                    shellControlsMenu.closeMenu();
                    settingsWindow.open();
                }
            }
            DropdownMenuHeader {
                text: "daemon"
            }
            UsageMenuItem {
                label: "Status"
                labelColor: Daemon.connected ? AppConstants.indicatorOnColor : AppConstants.dangerColor
                valueText: {
                    switch (Daemon.connectionState) {
                    case "connected":
                        return "connected";
                    case "connecting":
                        return "connecting…";
                    case "incompatible":
                        return "incompatible";
                    }
                    return "not reachable";
                }
                detailLabel: {
                    switch (Daemon.connectionState) {
                    case "incompatible":
                        return Daemon.daemonProtocol > 0 ? `The daemon speaks protocol ${Daemon.daemonProtocol}, the shell ${Daemon.protocol}` : "The daemon's hello has no protocol version";
                    case "disconnected":
                        return "Retrying. Check: systemctl --user status qs-conf-daemon";
                    }
                    return "";
                }
            }
            UsageMenuItem {
                visible: Daemon.daemonVersion !== ""
                label: "Version"
                valueText: Daemon.daemonVersion
                detailLabel: "Protocol"
                detailValueText: String(Daemon.daemonProtocol)
            }
            UsageMenuItem {
                visible: Daemon.connected
                label: "Ping"
                navKey: "p"
                valueText: shellControlsMenu.pingResult !== "" ? shellControlsMenu.pingResult : "click to ping"
                action: () => {
                    shellControlsMenu.pingResult = "…";
                    Daemon.ping((ms, error) => {
                        shellControlsMenu.pingResult = error !== undefined ? error : `pong in ${ms} ms`;
                    });
                }
            }
        }
    }
}
