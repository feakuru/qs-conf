import QtQuick
import QtQuick.Layouts
import Quickshell

DropdownMenu {
    id: diskIndicator
    // The daemon's `disk` topic: {busy}; 0 while it's unreachable.
    readonly property int busyPercent: Daemon.connected && diskTopic.latest ? diskTopic.latest.busy : 0
    // From the daemon's `disk.details` topic: `disks` is the layout of the menu and only
    // reassigned when it changes, so its rows are kept while `diskStats`
    // updates their values.
    property var disks: []
    property string disksJson: ""
    property var diskStats: ({})
    readonly property bool detailsLoaded: Daemon.connected && diskDetailsTopic.latest !== null
    property var topProcesses: []
    readonly property int topProcessesShown: 3
    readonly property int topProcessesMax: 10
    // Filesystems at least this full get a red bar.
    readonly property int fullPercent: 90

    toggleIconSource: Qt.resolvedUrl("assets/icons/fontawesome/solid/hard-drive.svg")

    // How busy the busiest disk is.
    Rectangle {
        z: -1
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.leftMargin: AppConstants.loadBarInset
        anchors.right: parent.right
        anchors.rightMargin: AppConstants.loadBarInset
        height: (diskIndicator.busyPercent / 100) * parent.height
        color: AppConstants.indicatorBarColor
    }

    menuWidth: 450
    opensUpward: true
    menuComponent: Component {
        ColumnLayout {
            spacing: 0

            DropdownMenuItem {
                visible: !diskIndicator.detailsLoaded
                StyledText {
                    font.pixelSize: AppConstants.fontSize(16)
                    text: "…"
                }
            }
            Repeater {
                model: diskIndicator.disks
                delegate: ColumnLayout {
                    id: diskSection
                    required property var modelData
                    readonly property var diskStats: diskIndicator.diskStats[`disk:${modelData.name}`] || null

                    Layout.fillWidth: true
                    spacing: 0

                    DropdownMenuHeader {
                        text: diskSection.modelData.title
                    }

                    // Activity, for actual disks (not the "Other" group).
                    UsageMenuItem {
                        visible: diskSection.modelData.name !== ""
                        label: diskSection.diskStats ? diskSection.diskStats.label : "…"
                        valueText: diskSection.diskStats ? diskSection.diskStats.value : ""
                        percent: diskSection.diskStats ? diskSection.diskStats.percent : 0
                    }

                    Repeater {
                        model: diskSection.modelData.mounts
                        delegate: UsageMenuItem {
                            required property var modelData
                            readonly property var mountStats: diskIndicator.diskStats[`mount:${modelData.id}`] || null

                            label: modelData.label
                            labelElide: Text.ElideMiddle
                            valueText: mountStats ? mountStats.value : "…"
                            detailLabel: modelData.details
                            detailValueText: mountStats ? mountStats.detail : ""
                            percent: mountStats ? mountStats.percent : 0
                            barColor: percent >= diskIndicator.fullPercent ? AppConstants.dangerBarColor : AppConstants.memoryBarColor
                        }
                    }
                }
            }
            DropdownMenuHeader {
                // Other users' processes, including root's, can't be inspected.
                text: "Top processes (yours)"
            }
            ScrollingMenuList {
                rowCount: processesRepeater.count
                maxVisibleRows: diskIndicator.topProcessesShown

                Repeater {
                    id: processesRepeater
                    // At least `topProcessesShown` rows, so the menu keeps its size
                    // while few processes do I/O. Keyed on the number of rows only,
                    // so rows are only recreated when it changes; their values are
                    // swapped in place.
                    model: Math.max(diskIndicator.topProcessesShown, Math.min(diskIndicator.topProcesses.length, diskIndicator.topProcessesMax))
                    delegate: UsageMenuItem {
                        required property int index
                        readonly property var processInfo: diskIndicator.topProcesses[index] || null
                        readonly property bool showsEmptyHint: index === 0 && diskIndicator.detailsLoaded && diskIndicator.topProcesses.length === 0
                        // The first row is at the top of the scroll area, but
                        // still follows the rows above it.
                        showSeparator: true
                        label: processInfo ? processInfo.name : showsEmptyHint ? "No disk I/O" : diskIndicator.detailsLoaded ? "" : "…"
                        labelColor: showsEmptyHint ? AppConstants.mutedIconColor : AppConstants.styledTextColor
                        valueText: processInfo ? processInfo.value : ""
                        percent: processInfo ? processInfo.percent : 0
                    }
                }
            }
        }
    }

    DaemonTopic {
        id: diskTopic
        topic: "disk"
    }

    DaemonTopic {
        id: diskDetailsTopic
        topic: "disk.details"
        active: diskIndicator.menuVisible

        onData: details => {
            let disksJson = JSON.stringify(details.disks || []);
            if (disksJson !== diskIndicator.disksJson) {
                diskIndicator.disksJson = disksJson;
                diskIndicator.disks = details.disks || [];
            }
            diskIndicator.diskStats = details.stats || {};
            diskIndicator.topProcesses = details.processes || [];
        }
    }
}
