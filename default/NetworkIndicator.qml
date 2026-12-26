import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Networking

DropdownMenu {
    id: netIndicator
    toggleTextFont.pixelSize: AppConstants.fontSize(16)
    menuWidth: 450
    // The daemon's `net` topic: {device, rx, tx, rx_text, tx_text} of the
    // first active ethernet or Wi-Fi device; null while it's unreachable.
    readonly property var netSpeed: Daemon.connected ? netTopic.latest : null
    readonly property string txText: netSpeed ? netSpeed.tx_text : "…"
    readonly property string rxText: netSpeed ? netSpeed.rx_text : "…"
    // The daemon says there's no active ethernet or Wi-Fi device (false while
    // it's unreachable or hasn't sent anything yet).
    readonly property bool notConnected: netSpeed !== null && netSpeed.device === ""
    // The daemon's `net.details` topic, running while the menu is open:
    // {processes (nethogs), interfaces, error}. `processes` and `interfaces`
    // are null until their first readings, which take a moment.
    readonly property var netDetails: Daemon.connected ? netDetailsTopic.latest : null
    readonly property bool processesLoaded: netDetails !== null && netDetails.processes !== null
    readonly property var topProcesses: processesLoaded ? netDetails.processes : []
    // The active device (the bar's) first, always, then the other physical
    // interfaces and VPN tunnels with traffic, by name.
    readonly property bool interfacesLoaded: netDetails !== null && netDetails.interfaces !== null
    readonly property var interfaces: interfacesLoaded ? netDetails.interfaces : []
    readonly property string processesError: netDetails ? netDetails.error : ""
    readonly property int topProcessCount: 5

    // The daemon's `net.limits` topic: {available, error, interfaces: [{name,
    // present, download, upload, download_text, upload_text, remembered,
    // download_foreign, upload_foreign}]}. Subscribed all the time, not only
    // while the menu is open, so that the icon can show that the bar's device
    // is limited (the daemon re-reads it every 5 s and sends only changes).
    readonly property var netLimits: Daemon.connected ? netLimitsTopic.latest : null
    readonly property bool activeDeviceLimited: {
        if (!netLimits || !netSpeed || netSpeed.device === "") {
            return false;
        }
        let row = netLimits.interfaces.find(row => row.name === netSpeed.device);
        return row !== undefined && (row.download !== null || row.upload !== null);
    }
    // What net.limit calls asked for that the topic doesn't show yet:
    // interface name -> {download, upload, remembered}. The menu shows these
    // instead, so its switches don't flick back meanwhile and a second change
    // builds on the first.
    property var requestedLimits: ({})
    property int limitCallsPending: 0
    property string limitError: ""

    // Sets both directions (bytes/s, or null for no limit); `remember` keeps
    // them across reboots and reconnects.
    function setLimits(name, download, upload, remember) {
        let limited = download !== null || upload !== null;
        let requested = Object.assign({}, netIndicator.requestedLimits);
        requested[name] = {
            download: download,
            upload: upload,
            remembered: remember && limited
        };
        netIndicator.requestedLimits = requested;
        netIndicator.limitError = "";
        netIndicator.limitCallsPending++;
        requestedLimitsTimer.stop();
        Daemon.call("net.limit", {
            interface: name,
            download: download,
            upload: upload,
            remember: remember && limited
        }, (result, error) => {
            netIndicator.limitCallsPending--;
            if (error !== undefined) {
                netIndicator.limitError = `Couldn't change ${name}'s limits: ${error}`;
                let remaining = Object.assign({}, netIndicator.requestedLimits);
                delete remaining[name];
                netIndicator.requestedLimits = remaining;
            }
            if (netIndicator.limitCallsPending === 0) {
                requestedLimitsTimer.restart();
            }
        });
    }

    function forgetShownRequests(state) {
        let remaining = {};
        let shown = false;
        for (let name in netIndicator.requestedLimits) {
            let wanted = netIndicator.requestedLimits[name];
            let row = state.interfaces.find(row => row.name === name);
            if (row && row.download === wanted.download && row.upload === wanted.upload && row.remembered === wanted.remembered) {
                shown = true;
            } else {
                remaining[name] = wanted;
            }
        }
        if (shown) {
            netIndicator.requestedLimits = remaining;
        }
    }

    // Null on machines without Wi-Fi, or until NetworkManager reports it.
    readonly property var wifiDevice: [...Networking.devices.values].find(device => device.type === DeviceType.Wifi) || null
    readonly property bool wifiAvailable: wifiDevice !== null
    readonly property bool wifiEnabled: Networking.wifiEnabled
    // Connected first, then saved networks, then by signal strength. Unknown
    // networks are only listed while scanning, i.e. while the menu is open.
    readonly property var wifiNetworks: {
        if (!wifiEnabled || !wifiDevice) {
            return [];
        }
        return [...wifiDevice.networks.values].filter(network => network.name !== "").sort((lhs, rhs) => {
            if (lhs.connected !== rhs.connected) {
                return lhs.connected ? -1 : 1;
            }
            if (lhs.known !== rhs.known) {
                return lhs.known ? -1 : 1;
            }
            return rhs.signalStrength - lhs.signalStrength;
        });
    }
    // The network a connection was last started for, to report its failure
    // even if its row has disappeared from the list in the meantime.
    property var pendingNetwork: null
    property bool pendingNetworkWasKnown: false
    property bool pendingNetworkGotPassword: false
    property string wifiError: ""
    property bool wifiRescanning: false
    readonly property int wifiNetworksShown: 3

    function usesPassword(network) {
        return network.security === WifiSecurityType.WpaPsk || network.security === WifiSecurityType.Wpa2Psk || network.security === WifiSecurityType.Sae;
    }

    function toggleWifiNetwork(network) {
        if (network.connected || network.state === ConnectionState.Connecting) {
            network.disconnect();
            return;
        }
        netIndicator.wifiError = "";
        netIndicator.pendingNetwork = network;
        netIndicator.pendingNetworkWasKnown = network.known;
        netIndicator.pendingNetworkGotPassword = false;
        if (network.known || network.security === WifiSecurityType.Open || network.security === WifiSecurityType.Owe) {
            network.connect();
        } else if (netIndicator.usesPassword(network)) {
            // Asked up front: connect() would save a profile without a
            // password first, which then fails.
            wifiPasswordPrompt.ask(network, "");
        } else {
            netIndicator.wifiError = `${network.name}: ${WifiSecurityType.toString(network.security)} networks can't be set up from here`;
        }
    }

    function rescanWifi() {
        if (!netIndicator.wifiDevice || wifiRescanProcess.running) {
            return;
        }
        wifiRescanProcess.command = ["nmcli", "device", "wifi", "rescan", "ifname", netIndicator.wifiDevice.name];
        wifiRescanProcess.running = true;
        netIndicator.wifiRescanning = true;
        wifiRescanFeedbackTimer.restart();
    }

    // Quickshell only scans (and lists unknown networks) while this is on.
    Binding {
        when: netIndicator.wifiDevice !== null
        target: netIndicator.wifiDevice
        property: "scannerEnabled"
        value: netIndicator.wifiEnabled && (netIndicator.menuVisible || wifiPasswordPrompt.visible)
    }

    Connections {
        target: netIndicator.pendingNetwork
        ignoreUnknownSignals: true

        function onConnectionFailed(reason) {
            let network = netIndicator.pendingNetwork;
            if (reason === ConnectionFailReason.NoSecrets && netIndicator.usesPassword(network)) {
                wifiPasswordPrompt.ask(network, netIndicator.pendingNetworkGotPassword ? "Wrong password, try again" : "");
                return;
            }
            netIndicator.wifiError = `Couldn't connect to ${network.name}: ${ConnectionFailReason.toString(reason)}`;
        }

        function onConnectedChanged() {
            if (netIndicator.pendingNetwork.connected) {
                netIndicator.wifiError = "";
            }
        }
    }

    WifiPasswordPrompt {
        id: wifiPasswordPrompt

        onSubmitted: (network, password) => {
            netIndicator.pendingNetworkGotPassword = true;
            network.connectWithPsk(password);
        }

        onCancelled: network => {
            // A failed attempt saves a profile with the wrong password; don't
            // leave it behind for networks that weren't saved before.
            if (network && network === netIndicator.pendingNetwork && !netIndicator.pendingNetworkWasKnown && network.known && !network.connected) {
                network.forget();
            }
        }
    }

    Process {
        id: wifiRescanProcess
    }

    Timer {
        id: requestedLimitsTimer
        // For calls the topic never shows: it only sends changes, and the
        // limits may have been as asked already.
        interval: 2000
        onTriggered: {
            if (netIndicator.limitCallsPending === 0) {
                netIndicator.requestedLimits = {};
            }
        }
    }

    Timer {
        id: wifiRescanFeedbackTimer
        // Roughly how long a scan takes; nmcli returns before it finishes.
        interval: 4000
        onTriggered: netIndicator.wifiRescanning = false
    }

    toggleIconSource: Qt.resolvedUrl("assets/icons/fontawesome/solid/earth.svg")
    // Tinted while the bar's device has a speed limit.
    toggleIconColor: activeDeviceLimited ? AppConstants.indicatorOnColor : AppConstants.iconColor
    // Speeds left of the icon, like VpnIndicator.
    toggleLeadingText: `${txText} 🢁\n${rxText} 🡻`
    toggleLeadingTextWidest: "999.99 MiB/s 🢁"
    balanceReservedWidth: true
    // Small enough that the two lines don't take up the bar's full height.
    toggleLeadingTextFont.pixelSize: AppConstants.fontSize(12)
    // Active connections by type, each only when there are any. Nerd Font
    // glyphs (md-ethernet, md-wifi, md-wifi-off), so they're monochrome like
    // the text. The Propo variant gives them their actual width; the regular
    // one lets them overflow to the right, which unbalances the padding.
    toggleTextFont.family: "FiraCode Nerd Font Propo"
    toggleText: {
        let parts = [];
        if (wiredConnectionCount > 0) {
            parts.push("\u{F0200}");
        }
        if (wifiConnectionCount > 0) {
            parts.push("\u{F05A9}");
        }
        return parts.length > 0 ? parts.join(" ") : "\u{F05AA}";
    }

    readonly property int wiredConnectionCount: [...Networking.devices.values].filter(device => device.type === DeviceType.Wired && device.connected).length
    readonly property int wifiConnectionCount: [...Networking.devices.values].filter(device => device.type === DeviceType.Wifi && device.connected).length

    DaemonTopic {
        id: netTopic
        topic: "net"
    }

    DaemonTopic {
        id: netDetailsTopic
        topic: "net.details"
        active: netIndicator.menuVisible
    }

    DaemonTopic {
        id: netLimitsTopic
        topic: "net.limits"
        onData: state => netIndicator.forgetShownRequests(state)
    }

    menuComponent: Component {
        ColumnLayout {
            spacing: 0

            DropdownMenuHeader {
                visible: !netIndicator.interfacesLoaded || netIndicator.interfaces.length > 0 || netIndicator.notConnected
                text: "Interfaces"
            }
            UsageMenuItem {
                // A placeholder for the active interface's row while the first
                // rates are being measured.
                visible: !netIndicator.interfacesLoaded && !netIndicator.notConnected
                label: "…"
            }
            DropdownMenuItem {
                visible: netIndicator.notConnected
                StyledText {
                    font.pixelSize: AppConstants.fontSize(16)
                    color: AppConstants.mutedIconColor
                    text: "Not connected"
                }
            }
            Repeater {
                // A count, not the array: rows are only recreated when an
                // interface starts or stops having traffic, not every second.
                model: netIndicator.interfaces.length
                delegate: UsageMenuItem {
                    readonly property var interfaceInfo: netIndicator.interfaces[index] || null
                    // Interface names can be long, and their end tells them
                    // apart: the menu widens to fit them, and only elides
                    // them if they don't fit on the screen.
                    labelElide: Text.ElideMiddle
                    fitsLabel: true
                    label: interfaceInfo ? interfaceInfo.name : ""
                    labelSuffix: interfaceInfo && interfaceInfo.active ? "[active]" : ""
                    valueText: interfaceInfo ? interfaceInfo.value : ""
                    valueTextWidest: "↑ 99.99 MiB/s · ↓ 99.99 MiB/s"
                }
            }
            DropdownMenuHeader {
                text: "Top processes"
            }
            DropdownMenuItem {
                // nethogs has nothing to monitor then, and fails with a long message.
                visible: netIndicator.notConnected
                StyledText {
                    font.pixelSize: AppConstants.fontSize(16)
                    color: AppConstants.mutedIconColor
                    text: "No active interface to monitor"
                }
            }
            DropdownMenuItem {
                visible: netIndicator.processesError !== "" && !netIndicator.notConnected
                Layout.preferredHeight: processesErrorText.implicitHeight + 16

                StyledText {
                    id: processesErrorText
                    anchors.centerIn: undefined
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: AppConstants.fontSize(16)
                    color: AppConstants.dangerColor
                    wrapMode: Text.Wrap
                    text: `${netIndicator.processesError} (see README for nethogs setup)`
                }
            }
            Repeater {
                // A fixed number of rows that only have their values swapped, so
                // hovering and the menu size stay stable between samples.
                model: netIndicator.processesError === "" && !netIndicator.notConnected ? netIndicator.topProcessCount : 0
                delegate: UsageMenuItem {
                    readonly property var processInfo: netIndicator.topProcesses[index] || null
                    // Often only a few processes are using the network.
                    label: processInfo ? processInfo.name : netIndicator.processesLoaded ? "" : "…"
                    valueText: processInfo ? processInfo.value : ""
                    percent: processInfo ? processInfo.percent : 0
                }
            }
            DropdownMenuHeader {
                visible: netIndicator.wifiAvailable
                text: "Wi-Fi"
            }
            DropdownMenuItem {
                visible: netIndicator.wifiAvailable
                navKey: "w"
                action: () => {
                    if (Networking.wifiHardwareEnabled) {
                        Networking.wifiEnabled = !Networking.wifiEnabled;
                    }
                }
                StyledText {
                    font.pixelSize: AppConstants.fontSize(18)
                    text: {
                        if (!Networking.wifiHardwareEnabled) {
                            return "Blocked by hardware switch";
                        }
                        return netIndicator.wifiEnabled ? "On · click to turn off" : "Off · click to turn on";
                    }
                }
                WindowActionButton {
                    visible: netIndicator.wifiEnabled
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    iconName: "arrows-rotate"
                    highlighted: netIndicator.wifiRescanning
                    navKey: "r"
                    action: () => netIndicator.rescanWifi()
                }
            }
            DropdownMenuItem {
                visible: netIndicator.wifiError !== ""
                Layout.preferredHeight: wifiErrorText.implicitHeight + 16
                action: () => {
                    netIndicator.wifiError = "";
                }

                StyledText {
                    id: wifiErrorText
                    anchors.centerIn: undefined
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: AppConstants.fontSize(16)
                    color: AppConstants.dangerColor
                    wrapMode: Text.Wrap
                    text: netIndicator.wifiError
                }
            }
            DropdownMenuItem {
                visible: netIndicator.wifiEnabled && netIndicator.wifiNetworks.length === 0
                StyledText {
                    font.pixelSize: AppConstants.fontSize(16)
                    color: AppConstants.mutedIconColor
                    text: "Scanning…"
                }
            }
            ScrollingMenuList {
                rowCount: wifiNetworksRepeater.count
                maxVisibleRows: netIndicator.wifiNetworksShown

                Repeater {
                    id: wifiNetworksRepeater
                    // ScriptModel keeps the rows of networks that are still
                    // listed, so re-sorting doesn't recreate them.
                    model: ScriptModel {
                        values: netIndicator.wifiNetworks
                    }
                    delegate: WifiNetworkMenuItem {
                        required property var modelData
                        // The first row is at the top of the scroll area, but
                        // still follows the rows above it.
                        showSeparator: true
                        network: modelData
                        action: () => netIndicator.toggleWifiNetwork(modelData)
                        forgetAction: () => modelData.forget()
                    }
                }
            }
            NetLimitsSection {
                limits: netIndicator.netLimits
                requested: netIndicator.requestedLimits
                activeDevice: netIndicator.netSpeed ? netIndicator.netSpeed.device : ""
                errorText: netIndicator.limitError
                onLimitRequested: (name, download, upload, remember) => netIndicator.setLimits(name, download, upload, remember)
                onErrorDismissed: netIndicator.limitError = ""
            }
        }
    }
}
