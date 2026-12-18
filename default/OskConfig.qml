pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

/// Options of the on-screen keyboard, changed in SettingsWindow or edited by
/// hand, kept in `.settings/osk.json` in this repository (gitignored, so each
/// machine has its own). It is created with the defaults below if it doesn't
/// exist, and changes to it apply right away. Invalid values fall back to the
/// defaults.
///
/// - `menuButton.position`: where the button that opens the keyboard's menu
///   sits, one of `menuButtonPositions`. These are the spots the angled
///   halves leave free: the outer corners, and the notches between the
///   halves at the top and bottom.
/// - `autoShow.when`: when the keyboard shows itself while a text field has
///   focus (and hides again once none has, if it showed itself), one of
///   `autoShowWhenValues`: `off` (never), `no-keyboard` (only while no
///   physical keyboard is attached) or `always`.
/// - `autoShow.skipPurposes`: text fields of these purposes never show it,
///   e.g. `["terminal"]`; any of `autoShowPurposes`.
/// - `autoShow.skipWindowClasses`: nor do text fields in windows of these
///   classes (Hyprland's, compared without case), e.g.
///   `["org.telegram.desktop"]`.
/// - `autoShow.newWindowDelayMs`: nor do text fields that get focus within
///   this many milliseconds of their window opening (chat apps focus their
///   message box right away); 0 turns this off.
///
/// The window checks don't apply to the shell's own prompts (ShellPrompts):
/// a field in one always shows the keyboard, except in the program picker,
/// which never does.
///
/// Settings changed from the keyboard's own menu or SettingsWindow (mode,
/// position, size, volume) are kept apart, in OskState.
Singleton {
    id: oskConfig

    readonly property var menuButtonPositions: ["top-left", "top-center", "top-right", "bottom-left", "bottom-center", "bottom-right"]
    readonly property string defaultMenuButtonPosition: "top-left"
    readonly property var autoShowWhenValues: ["off", "no-keyboard", "always"]
    readonly property string defaultAutoShowWhen: "no-keyboard"
    // The text field purposes the daemon's osk.input reports.
    readonly property var autoShowPurposes: ["normal", "alpha", "digits", "number", "phone", "url", "email", "name", "password", "pin", "date", "time", "datetime", "terminal"]
    readonly property int defaultNewWindowDelayMs: 500

    readonly property string menuButtonPosition: oskConfig.menuButtonPositions.includes(menuButtonAdapter.position) ? menuButtonAdapter.position : oskConfig.defaultMenuButtonPosition
    readonly property string autoShowWhen: oskConfig.autoShowWhenValues.includes(autoShowAdapter.when) ? autoShowAdapter.when : oskConfig.defaultAutoShowWhen
    readonly property var autoShowSkipPurposes: oskConfig.isPurposeList(autoShowAdapter.skipPurposes) ? Array.from(autoShowAdapter.skipPurposes) : []
    // Lower case.
    readonly property var autoShowSkipWindowClasses: oskConfig.isStringList(autoShowAdapter.skipWindowClasses) ? Array.from(autoShowAdapter.skipWindowClasses, windowClass => windowClass.toLowerCase()) : []
    readonly property real autoShowNewWindowDelayMs: oskConfig.isDelay(autoShowAdapter.newWindowDelayMs) ? autoShowAdapter.newWindowDelayMs : oskConfig.defaultNewWindowDelayMs

    // Not Array.isArray: a list read from JSON may reach QML as a sequence
    // rather than a JS array.
    function isList(value, isItem): bool {
        if (value === null || value === undefined || typeof value === "string" || typeof value.length !== "number") {
            return false;
        }
        for (let i = 0; i < value.length; ++i) {
            if (!isItem(value[i])) {
                return false;
            }
        }
        return true;
    }

    function isPurposeList(value): bool {
        return oskConfig.isList(value, item => oskConfig.autoShowPurposes.includes(item));
    }

    function isStringList(value): bool {
        return oskConfig.isList(value, item => typeof item === "string");
    }

    function isDelay(value): bool {
        return typeof value === "number" && Number.isFinite(value) && value >= 0;
    }

    function setMenuButtonPosition(position: string): void {
        if (oskConfig.menuButtonPositions.includes(position) && menuButtonAdapter.position !== position) {
            menuButtonAdapter.position = position;
        }
    }

    function setAutoShowWhen(when: string): void {
        if (oskConfig.autoShowWhenValues.includes(when) && autoShowAdapter.when !== when) {
            autoShowAdapter.when = when;
        }
    }

    function setAutoShowSkipPurpose(purpose: string, skip: bool): void {
        if (!oskConfig.autoShowPurposes.includes(purpose)) {
            return;
        }
        let purposes = oskConfig.autoShowSkipPurposes.slice();
        if (skip && !purposes.includes(purpose)) {
            purposes.push(purpose);
        } else if (!skip) {
            purposes = purposes.filter(item => item !== purpose);
        }
        if (JSON.stringify(purposes) !== JSON.stringify(oskConfig.autoShowSkipPurposes)) {
            autoShowAdapter.skipPurposes = purposes;
        }
    }

    function addAutoShowSkipWindowClass(windowClass: string): void {
        let normalized = windowClass.trim().toLowerCase();
        if (normalized === "" || oskConfig.autoShowSkipWindowClasses.includes(normalized)) {
            return;
        }
        autoShowAdapter.skipWindowClasses = oskConfig.autoShowSkipWindowClasses.concat([normalized]);
    }

    function removeAutoShowSkipWindowClass(windowClass: string): void {
        let normalized = windowClass.toLowerCase();
        let classes = oskConfig.autoShowSkipWindowClasses.filter(item => item !== normalized);
        if (classes.length !== oskConfig.autoShowSkipWindowClasses.length) {
            autoShowAdapter.skipWindowClasses = classes;
        }
    }

    function setAutoShowNewWindowDelayMs(delayMs: real): void {
        if (!oskConfig.isDelay(delayMs)) {
            return;
        }
        let rounded = Math.round(delayMs);
        if (rounded !== oskConfig.autoShowNewWindowDelayMs) {
            autoShowAdapter.newWindowDelayMs = rounded;
        }
    }

    FileView {
        id: configFile
        path: Quickshell.shellPath("../.settings/osk.json")
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: saveTimer.restart()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound) {
                writeAdapter();
            }
        }

        JsonAdapter {
            property JsonObject menuButton: JsonObject {
                id: menuButtonAdapter

                property string position: oskConfig.defaultMenuButtonPosition

                onPositionChanged: {
                    if (!oskConfig.menuButtonPositions.includes(position)) {
                        console.warn(`OskConfig: menuButton.position "${position}" isn't one of ${oskConfig.menuButtonPositions.join(", ")}; using ${oskConfig.defaultMenuButtonPosition}`);
                    }
                }
            }

            property JsonObject autoShow: JsonObject {
                id: autoShowAdapter

                property string when: oskConfig.defaultAutoShowWhen
                property var skipPurposes: []
                property var skipWindowClasses: []
                // var rather than int, so that e.g. a string is reported
                // instead of being converted.
                property var newWindowDelayMs: oskConfig.defaultNewWindowDelayMs

                onWhenChanged: {
                    if (!oskConfig.autoShowWhenValues.includes(when)) {
                        console.warn(`OskConfig: autoShow.when "${when}" isn't one of ${oskConfig.autoShowWhenValues.join(", ")}; using ${oskConfig.defaultAutoShowWhen}`);
                    }
                }
                onSkipPurposesChanged: {
                    if (!oskConfig.isPurposeList(skipPurposes)) {
                        console.warn(`OskConfig: autoShow.skipPurposes ${JSON.stringify(skipPurposes)} isn't a list of ${oskConfig.autoShowPurposes.join(", ")}; using []`);
                    }
                }
                onSkipWindowClassesChanged: {
                    if (!oskConfig.isStringList(skipWindowClasses)) {
                        console.warn(`OskConfig: autoShow.skipWindowClasses ${JSON.stringify(skipWindowClasses)} isn't a list of strings; using []`);
                    }
                }
                onNewWindowDelayMsChanged: {
                    if (!oskConfig.isDelay(newWindowDelayMs)) {
                        console.warn(`OskConfig: autoShow.newWindowDelayMs ${JSON.stringify(newWindowDelayMs)} isn't a number of milliseconds (0 or more); using ${oskConfig.defaultNewWindowDelayMs}`);
                    }
                }
            }
        }
    }

    Timer {
        id: saveTimer
        interval: 500
        onTriggered: configFile.writeAdapter()
    }
}
