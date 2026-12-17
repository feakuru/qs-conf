import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth

DropdownMenu {
    id: bluetoothIndicator

    // Null until BlueZ reports an adapter (e.g. right at startup, or on
    // machines without Bluetooth).
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool adapterEnabled: adapter ? adapter.enabled : false
    readonly property bool adapterDiscovering: adapter ? adapter.discovering : false
    readonly property var devices: adapter ? [...adapter.devices.values] : []
    // Connected first, then by name.
    readonly property var pairedDevices: adapterEnabled ? devices.filter(device => device.paired).sort((lhs, rhs) => {
        if (lhs.connected !== rhs.connected) {
            return lhs.connected ? -1 : 1;
        }
        return lhs.name.localeCompare(rhs.name);
    }) : []
    // Only while discovering. Devices being paired first, then the ones
    // that report a name, then by name.
    readonly property var nearbyDevices: adapterDiscovering ? devices.filter(device => !device.paired).sort((lhs, rhs) => {
        if (lhs.pairing !== rhs.pairing) {
            return lhs.pairing ? -1 : 1;
        }
        let lhsNamed = lhs.deviceName !== "";
        let rhsNamed = rhs.deviceName !== "";
        if (lhsNamed !== rhsNamed) {
            return lhsNamed ? -1 : 1;
        }
        return lhs.name.localeCompare(rhs.name);
    }) : []
    readonly property int devicesShown: 5
    // Set when discovery is started from this menu, so it can be stopped
    // again when the menu closes.
    property bool startedDiscovery: false
    // The device last being paired from this menu, connected once paired.
    property var pairingDevice: null
    // The adapter was made pairable for pairingDevice, and is made
    // unpairable again once that's done.
    property bool restorePairable: false
    // BlueZ reports soft (software, e.g. airplane mode) and hard (hardware
    // switch) rfkill blocks alike; only a hard block can't be lifted here.
    readonly property bool adapterBlocked: adapter ? adapter.state === BluetoothAdapterState.Blocked : false
    // The daemon's `bluetooth` topic (rfkill): {available, soft, hard}.
    readonly property var rfkill: Daemon.connected ? bluetoothTopic.latest : null
    readonly property bool hardBlocked: rfkill ? rfkill.hard : false
    // Set when turning on a soft-blocked adapter: it's unblocked first, and
    // powered on once BlueZ reports it as no longer blocked.
    property bool enableAfterUnblock: false
    // A bluetooth.unblock call is pending.
    property bool unblocking: false

    function toggleAdapter() {
        let adapter = bluetoothIndicator.adapter;
        if (!adapter) {
            return;
        }
        if (bluetoothIndicator.adapterBlocked) {
            if (!bluetoothIndicator.hardBlocked && !bluetoothIndicator.unblocking) {
                bluetoothIndicator.enableAfterUnblock = true;
                bluetoothIndicator.unblocking = Daemon.call("bluetooth.unblock", {}, (result, error) => {
                    bluetoothIndicator.unblocking = false;
                    if (error !== undefined) {
                        console.warn("BluetoothIndicator: bluetooth.unblock failed:", error);
                        bluetoothIndicator.enableAfterUnblock = false;
                    }
                });
            }
            return;
        }
        adapter.enabled = !adapter.enabled;
    }

    onAdapterBlockedChanged: {
        if (!adapterBlocked && enableAfterUnblock) {
            enableAfterUnblock = false;
            if (adapter) {
                adapter.enabled = true;
            }
        }
    }

    DaemonTopic {
        id: bluetoothTopic
        topic: "bluetooth"
    }

    // The daemon's `controllers` topic, for the batteries BlueZ doesn't know
    // (game controllers): {percent, status} by Bluetooth address, for the
    // ones whose level is known.
    DaemonTopic {
        id: controllersTopic
        topic: "controllers"
        active: bluetoothIndicator.menuVisible
    }
    readonly property var controllerBatteries: {
        let payload = Daemon.connected ? controllersTopic.latest : null;
        let batteries = {};
        for (let controller of payload ? payload.controllers : []) {
            if (controller.address !== "" && controller.battery && controller.battery.percent !== null) {
                batteries[controller.address] = controller.battery;
            }
        }
        return batteries;
    }

    function toggleDiscovery() {
        if (!bluetoothIndicator.adapter) {
            return;
        }
        let discovering = !bluetoothIndicator.adapter.discovering;
        bluetoothIndicator.adapter.discovering = discovering;
        bluetoothIndicator.startedDiscovery = discovering;
    }

    function toggleNearbyDevice(device) {
        if (device.pairing) {
            device.cancelPair();
            return;
        }
        // Without a registered BlueZ agent (nothing registers one here), the
        // adapter isn't pairable, and pairing then doesn't store a link key:
        // BlueZ rejects HID devices that aren't bonded (e.g. a DualSense)
        // when they connect. So the adapter is pairable while pairing.
        let adapter = bluetoothIndicator.adapter;
        if (adapter && !adapter.pairable) {
            adapter.pairable = true;
            bluetoothIndicator.restorePairable = true;
        }
        // Trusted before pairing, as without an agent BlueZ rejects the
        // connections an untrusted device opens (controllers connect
        // themselves right after pairing).
        device.trusted = true;
        bluetoothIndicator.pairingDevice = device;
        device.pair();
    }

    function finishPairing() {
        if (bluetoothIndicator.restorePairable) {
            if (bluetoothIndicator.adapter) {
                bluetoothIndicator.adapter.pairable = false;
            }
            bluetoothIndicator.restorePairable = false;
        }
        bluetoothIndicator.pairingDevice = null;
    }

    toggleIconColor: adapterEnabled ? AppConstants.bluetoothColor : AppConstants.iconColor
    // The glyph is a narrow oval, so it looks smaller than the other icons at the same size.
    toggleIconSize: 32
    toggleIconSource: Qt.resolvedUrl("assets/icons/fontawesome/brands/bluetooth.svg")

    toggleTextFont.pixelSize: AppConstants.fontSize(16)
    toggleText: {
        let connectedCount = bluetoothIndicator.devices.filter(device => device.state == BluetoothDeviceState.Connected).length;
        return connectedCount > 0 ? `[${connectedCount}]` : "";
    }

    onMenuVisibleChanged: {
        // Discovery keeps the radio busy, so it only runs while it's useful.
        if (!menuVisible && startedDiscovery) {
            if (adapter && adapter.discovering) {
                adapter.discovering = false;
            }
            startedDiscovery = false;
        }
    }

    Connections {
        target: bluetoothIndicator.pairingDevice
        ignoreUnknownSignals: true

        function onPairedChanged() {
            let device = bluetoothIndicator.pairingDevice;
            if (device && device.paired) {
                // Some devices (e.g. controllers) connect by themselves.
                if (!device.connected) {
                    device.connect();
                }
                bluetoothIndicator.finishPairing();
            }
        }

        // BlueZ reports `paired` before the pairing call returns, so a
        // device that's still unpaired here failed to pair or was cancelled.
        function onPairingChanged() {
            let device = bluetoothIndicator.pairingDevice;
            if (device && !device.pairing && !device.paired) {
                device.trusted = false;
                bluetoothIndicator.finishPairing();
            }
        }
    }

    menuWidth: 450
    menuComponent: Component {
        ColumnLayout {
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                spacing: 0

                IconMenuItem {
                    iconNames: ["power-off"]
                    iconColor: bluetoothIndicator.adapterEnabled ? AppConstants.bluetoothColor : AppConstants.mutedIconColor
                    textPixelSize: 15
                    navKey: "p"
                    action: () => bluetoothIndicator.toggleAdapter()
                    text: {
                        let adapter = bluetoothIndicator.adapter;
                        if (!adapter) {
                            return "no adapter";
                        }
                        if (bluetoothIndicator.enableAfterUnblock) {
                            return "turning on…";
                        }
                        switch (adapter.state) {
                        case BluetoothAdapterState.Blocked:
                            // A soft block is just "off" as far as the user is concerned.
                            return bluetoothIndicator.hardBlocked ? "hardware blocked" : "bluetooth off";
                        case BluetoothAdapterState.Enabling:
                            return "turning on…";
                        case BluetoothAdapterState.Disabling:
                            return "turning off…";
                        }
                        return adapter.enabled ? "bluetooth on" : "bluetooth off";
                    }
                }

                Separator {
                    thickness: 1
                }

                // Stays in place (dimmed) while the adapter is off, so the row
                // doesn't change its layout.
                IconMenuItem {
                    enabled: bluetoothIndicator.adapterEnabled
                    opacity: enabled ? 1 : 0.5
                    iconNames: ["magnifying-glass"]
                    iconColor: bluetoothIndicator.adapterDiscovering ? AppConstants.bluetoothColor : AppConstants.iconColor
                    text: bluetoothIndicator.adapterDiscovering ? "searching…" : "find devices"
                    textPixelSize: 15
                    navKey: "f"
                    action: () => bluetoothIndicator.toggleDiscovery()
                }
            }
            DropdownMenuHeader {
                visible: bluetoothIndicator.pairedDevices.length > 0
                text: "Devices"
            }
            ScrollingMenuList {
                rowCount: pairedDevicesRepeater.count
                maxVisibleRows: bluetoothIndicator.devicesShown

                Repeater {
                    id: pairedDevicesRepeater
                    // ScriptModel keeps the rows of devices that are still listed,
                    // so re-sorting doesn't recreate them.
                    model: ScriptModel {
                        values: bluetoothIndicator.pairedDevices
                    }
                    delegate: BluetoothDeviceMenuItem {
                        required property var modelData
                        // The first row is at the top of the scroll area, but
                        // still follows the rows above it.
                        showSeparator: true
                        device: modelData
                        controllerBattery: bluetoothIndicator.controllerBatteries[modelData.address] ?? null
                        action: () => {
                            if (modelData.connected) {
                                modelData.disconnect();
                            } else {
                                modelData.connect();
                            }
                        }
                        forgetAction: () => modelData.forget()
                    }
                }
            }
            DropdownMenuHeader {
                visible: bluetoothIndicator.adapterDiscovering
                text: "Nearby devices"
            }
            DropdownMenuItem {
                visible: bluetoothIndicator.adapterDiscovering && bluetoothIndicator.nearbyDevices.length === 0
                StyledText {
                    font.pixelSize: AppConstants.fontSize(16)
                    color: AppConstants.mutedIconColor
                    text: "Searching…"
                }
            }
            ScrollingMenuList {
                rowCount: nearbyDevicesRepeater.count
                maxVisibleRows: bluetoothIndicator.devicesShown

                Repeater {
                    id: nearbyDevicesRepeater
                    model: ScriptModel {
                        values: bluetoothIndicator.nearbyDevices
                    }
                    delegate: BluetoothDeviceMenuItem {
                        required property var modelData
                        showSeparator: true
                        device: modelData
                        action: () => bluetoothIndicator.toggleNearbyDevice(modelData)
                    }
                }
            }
        }
    }
}
