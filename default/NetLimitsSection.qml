import QtQuick
import QtQuick.Layouts
import Quickshell

// The network menu's speed limits (the daemon's `net.limits`): a row per
// interface with its limits, the bar's device first; clicking one shows its
// editor below the rows (download and upload, each on or off with a rate,
// and whether they're remembered), and a row's button clears its limits.
// Changes are only requested through `limitRequested`: NetworkIndicator
// calls the daemon, and passes back what it asked for (`requested`, shown
// until the topic has it) and the call's error (`errorText`).
ColumnLayout {
    id: section

    // The topic's payload, or null while there is none.
    property var limits: null
    // Interface name -> {download, upload, remembered}.
    property var requested: ({})
    // The bar's device (`net`'s `device`).
    property string activeDevice: ""
    property string errorText: ""

    signal limitRequested(string name, var download, var upload, bool remember)
    signal errorDismissed

    // The sliders' rates (bytes/s), roughly logarithmic, from 64 KiB/s to
    // 100 MiB/s (the daemon accepts 8 KiB/s and more).
    readonly property var presets: [64 * 1024, 256 * 1024, 512 * 1024, 1048576, 2 * 1048576, 5 * 1048576, 10 * 1048576, 25 * 1048576, 50 * 1048576, 100 * 1048576].map(bytes => ({
                bytes: bytes,
                text: section.formatRate(bytes)
            }))

    // As the daemon writes network rates (`*_text`): KiB/s or more, at most
    // two integer digits, two decimals. Only for rates it hasn't sent yet.
    function formatRate(bytes) {
        let units = ["KiB/s", "MiB/s", "GiB/s"];
        let value = bytes / 1024;
        let unit = 0;
        while (unit + 1 < units.length && value >= 99.995) {
            value /= 1024;
            unit++;
        }
        return `${value.toFixed(2)} ${units[unit]}`;
    }

    // The topic's rows with the requested changes applied: the bar's device
    // first, then the others by name, interfaces that aren't there last.
    readonly property var rows: {
        if (!section.limits) {
            return [];
        }
        let textOf = (rate, row, field) => rate === row[field] ? row[`${field}_text`] : rate === null ? "" : section.formatRate(rate);
        let rows = section.limits.interfaces.map(row => {
            let wanted = section.requested[row.name];
            if (!wanted) {
                return row;
            }
            return Object.assign({}, row, {
                download: wanted.download,
                upload: wanted.upload,
                download_text: textOf(wanted.download, row, "download"),
                upload_text: textOf(wanted.upload, row, "upload"),
                remembered: wanted.remembered
            });
        });
        let rank = row => row.name === section.activeDevice ? 0 : row.present ? 1 : 2;
        // Stable, so the daemon's order by name is kept within each rank.
        return rows.sort((lhs, rhs) => rank(lhs) - rank(rhs));
    }
    readonly property var rowsByName: {
        let byName = {};
        for (let row of section.rows) {
            byName[row.name] = row;
        }
        return byName;
    }

    // The interface whose editor is shown ("" for none).
    property string selectedName: ""
    readonly property var selectedRow: section.rowsByName[section.selectedName] ?? null
    readonly property bool selectedLimited: section.selectedRow !== null && (section.selectedRow.download !== null || section.selectedRow.upload !== null)
    // Limits can only be set on an interface that is there.
    readonly property bool selectedEditable: section.limits !== null && section.limits.available && section.selectedRow !== null && section.selectedRow.present

    function summary(row) {
        let parts = [];
        if (row.download !== null) {
            parts.push(`↓ ${row.download_text}`);
        }
        if (row.upload !== null) {
            parts.push(`↑ ${row.upload_text}`);
        }
        return parts.length > 0 ? parts.join(" · ") : "no limit";
    }

    function tags(row) {
        let tags = [];
        if (row.name === section.activeDevice) {
            tags.push("active");
        }
        if (!row.present) {
            tags.push("not connected");
        }
        if (row.remembered) {
            tags.push("remembered");
        }
        return tags.length > 0 ? `[${tags.join(", ")}]` : "";
    }

    Layout.fillWidth: true
    spacing: 0

    DropdownMenuHeader {
        text: "Speed limits"
    }
    DropdownMenuItem {
        visible: section.limits === null
        StyledText {
            font.pixelSize: AppConstants.fontSize(16)
            color: AppConstants.mutedIconColor
            text: "…"
        }
    }
    // The helper is missing or not allowed, or traffic control couldn't be
    // read.
    DropdownMenuItem {
        visible: section.limits !== null && section.limits.error !== ""
        implicitHeight: limitsErrorText.implicitHeight + 16

        StyledText {
            id: limitsErrorText
            anchors.centerIn: undefined
            anchors.fill: parent
            anchors.margins: 8
            font.pixelSize: AppConstants.fontSize(14)
            color: AppConstants.dangerColor
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            text: section.limits === null ? "" : section.limits.available ? section.limits.error : `Limits can't be changed: ${section.limits.error}`
        }
    }
    DropdownMenuItem {
        visible: section.errorText !== ""
        implicitHeight: callErrorText.implicitHeight + 16
        action: () => section.errorDismissed()

        StyledText {
            id: callErrorText
            anchors.centerIn: undefined
            anchors.fill: parent
            anchors.margins: 8
            font.pixelSize: AppConstants.fontSize(14)
            color: AppConstants.dangerColor
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            text: `${section.errorText} (click to dismiss)`
        }
    }
    DropdownMenuItem {
        visible: section.limits !== null && section.limits.error === "" && section.rows.length === 0
        StyledText {
            font.pixelSize: AppConstants.fontSize(16)
            color: AppConstants.mutedIconColor
            text: "No interfaces"
        }
    }
    Repeater {
        // Names, so that rows are only recreated when the interfaces
        // change, not on every update.
        model: ScriptModel {
            values: section.rows.map(row => row.name)
        }
        delegate: NetLimitMenuItem {
            id: limitRow
            required property string modelData
            readonly property var row: section.rowsByName[modelData] ?? null
            label: modelData
            labelSuffix: row ? section.tags(row) : ""
            valueText: row ? section.summary(row) : ""
            selected: section.selectedName === modelData
            canClear: row !== null && (row.download !== null || row.upload !== null)
            clearEnabled: section.limits !== null && section.limits.available
            clearAction: () => section.limitRequested(limitRow.modelData, null, null, false)
            action: () => section.selectedName = section.selectedName === limitRow.modelData ? "" : limitRow.modelData
        }
    }

    // The selected interface's editor.
    ColumnLayout {
        Layout.fillWidth: true
        visible: section.selectedRow !== null
        spacing: 0

        DropdownMenuItem {
            visible: section.selectedRow !== null && !section.selectedRow.present
            implicitHeight: absentText.implicitHeight + 16

            StyledText {
                id: absentText
                anchors.centerIn: undefined
                anchors.fill: parent
                anchors.margins: 8
                font.pixelSize: AppConstants.fontSize(14)
                color: AppConstants.mutedIconColor
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                text: `${section.selectedName} isn't there now: its remembered limits are set again when it's back.`
            }
        }
        NetLimitDirection {
            label: "download"
            iconName: "arrow-down"
            navKey: "d"
            subject: section.selectedName
            rate: section.selectedRow?.download ?? null
            rateText: section.selectedRow?.download_text ?? ""
            foreign: section.selectedRow?.download_foreign ?? false
            available: section.selectedEditable
            presets: section.presets
            onRateRequested: rate => {
                let row = section.selectedRow;
                section.limitRequested(row.name, rate, row.upload, row.remembered);
            }
        }
        NetLimitDirection {
            label: "upload"
            iconName: "arrow-up"
            navKey: "u"
            subject: section.selectedName
            rate: section.selectedRow?.upload ?? null
            rateText: section.selectedRow?.upload_text ?? ""
            foreign: section.selectedRow?.upload_foreign ?? false
            available: section.selectedEditable
            presets: section.presets
            onRateRequested: rate => {
                let row = section.selectedRow;
                section.limitRequested(row.name, row.download, rate, row.remembered);
            }
        }
        // Removing the limits forgets them, so there's nothing to remember
        // without one.
        ToggleMenuItem {
            text: section.selectedLimited ? "Remember: set again at login and on reconnect" : "Remember (needs a limit)"
            checked: section.selectedRow?.remembered ?? false
            available: section.selectedEditable && section.selectedLimited
            navKey: "m"
            toggle: () => {
                let row = section.selectedRow;
                section.limitRequested(row.name, row.download, row.upload, !row.remembered);
            }
        }
    }
}
