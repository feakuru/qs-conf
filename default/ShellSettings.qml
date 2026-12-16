pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

/// The user's settings for the shell's look, changed in SettingsWindow;
/// AppConstants reads them from here. So far:
/// - `fontFamily`: the font of all the shell's text ("" for the default).
///   A font that isn't installed (any more) counts as the default;
/// - `fontWeight`: its weight, 100 (thin) to 900 (black), 400 being regular;
/// - `fontScale`: a factor for all text sizes, `minFontScale` to
///   `maxFontScale`;
/// - `colors`: {dark: {…}, light: {…}}, colours replacing AppConstants'
///   defaults for each theme mode (see ThemeMode), by AppConstants property
///   name, as "#RRGGBB" or "#AARRGGBB".
///
/// They are kept in `settings.json` at the root of this repository
/// (gitignored, so each machine has its own), which is only created once
/// something is changed. Changes made to the file show up right away.
Singleton {
    id: shellSettings

    readonly property string defaultFontFamily: "FiraCode Nerd Font"
    // Read once: fonts installed while the shell runs show up after a reload.
    readonly property var installedFontFamilies: Qt.fontFamilies()
    readonly property real minFontScale: 0.8
    readonly property real maxFontScale: 1.25

    readonly property string fontFamily: {
        let family = settingsAdapter.fontFamily;
        return typeof family === "string" && shellSettings.installedFontFamilies.includes(family) ? family : shellSettings.defaultFontFamily;
    }
    readonly property int fontWeight: shellSettings.roundWeight(settingsAdapter.fontWeight)
    readonly property real fontScale: {
        let scale = settingsAdapter.fontScale;
        return typeof scale === "number" && isFinite(scale) ? Math.min(Math.max(scale, shellSettings.minFontScale), shellSettings.maxFontScale) : 1;
    }

    // The theme mode whose colours are shown and edited.
    readonly property string colorMode: ThemeMode.isDark ? ThemeMode.dark : ThemeMode.light
    // The valid colours of colorMode, by AppConstants property name.
    readonly property var colors: {
        let all = settingsAdapter.colors;
        let saved = all && typeof all === "object" ? all[shellSettings.colorMode] : null;
        let colors = {};
        if (saved && typeof saved === "object") {
            for (let key of Object.keys(saved)) {
                if (typeof saved[key] === "string" && /^#([0-9a-f]{6}|[0-9a-f]{8})$/i.test(saved[key])) {
                    colors[key] = saved[key];
                }
            }
        }
        return colors;
    }

    // To a multiple of 100 within 100-900; regular for anything else.
    function roundWeight(weight) {
        return typeof weight === "number" && isFinite(weight) ? Math.min(Math.max(Math.round(weight / 100) * 100, 100), 900) : 400;
    }

    function setFontFamily(family: string): void {
        settingsAdapter.fontFamily = family === shellSettings.defaultFontFamily ? "" : family;
    }

    function setFontWeight(weight: int): void {
        settingsAdapter.fontWeight = shellSettings.roundWeight(weight);
    }

    function setFontScale(scale: real): void {
        settingsAdapter.fontScale = Math.min(Math.max(scale, shellSettings.minFontScale), shellSettings.maxFontScale);
    }

    function resetFont(): void {
        settingsAdapter.fontFamily = "";
        settingsAdapter.fontWeight = 400;
        settingsAdapter.fontScale = 1;
    }

    // `color`: e.g. a QML color's toString(), "#RRGGBB" or "#AARRGGBB".
    function setColor(key: string, color: string): void {
        shellSettings.changeColors(colors => {
            colors[key] = color;
        });
    }

    function resetColor(key: string): void {
        shellSettings.changeColors(colors => {
            delete colors[key];
        });
    }

    function resetColors(): void {
        shellSettings.changeColors(colors => {
            for (let key of Object.keys(colors)) {
                delete colors[key];
            }
        });
    }

    // Calls `change` with a copy of colorMode's saved colours, then saves it.
    function changeColors(change) {
        let all = settingsAdapter.colors && typeof settingsAdapter.colors === "object" ? Object.assign({}, settingsAdapter.colors) : {};
        let saved = all[shellSettings.colorMode];
        let colors = saved && typeof saved === "object" ? Object.assign({}, saved) : {};
        change(colors);
        all[shellSettings.colorMode] = colors;
        settingsAdapter.colors = all;
    }

    FileView {
        id: settingsFile
        path: Quickshell.shellPath("../settings.json")
        // Loaded before anything is drawn, so the text doesn't switch from
        // the default font to the chosen one on startup.
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        // Sliders change these continuously; they're saved once the changes
        // stop.
        onAdapterUpdated: saveTimer.restart()

        JsonAdapter {
            id: settingsAdapter

            property string fontFamily: ""
            property real fontWeight: 400
            property real fontScale: 1
            property var colors: ({})
        }
    }

    Timer {
        id: saveTimer
        interval: 500
        onTriggered: settingsFile.writeAdapter()
    }
}
