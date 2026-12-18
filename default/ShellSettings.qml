pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

/// The user's settings for the shell's look and behaviour, changed in
/// SettingsWindow; AppConstants and the other singletons read them from here.
/// Each section is its own JSON file in `.settings/` at the root of this
/// repository (gitignored, so each machine has its own), only created once
/// something in it is changed. Changes made to the files show up right away.
///
/// - `font.json`:
///   - `fontFamily`: the font of all the shell's text ("" for the default).
///     A font that isn't installed (any more) counts as the default;
///   - `fontWeight`: its weight, 100 (thin) to 900 (black), 400 being regular;
///   - `fontScale`: a factor for all text sizes, `minFontScale` to
///     `maxFontScale`;
/// - `colors.json`: `colors: {dark: {…}, light: {…}}`, colours replacing
///   AppConstants' defaults for each theme mode (see ThemeMode), by AppConstants
///   property name, as "#RRGGBB" or "#AARRGGBB";
/// - `theme.json`: `defaultMode`, "dark" or "light", the theme mode the desktop
///   switches to when the shell starts (see ThemeMode);
/// - `bar.json`: `height`, the bars' height in pixels (`minBarHeight` to
///   `maxBarHeight`), and `widgets`, an object of bar widget id to `false` for
///   the widgets that are hidden (missing entries are shown; see
///   `widgetVisible` and `BarSettingsPage.qml` for the ids);
/// - `notifications.json`: `doNotDisturb` (only critical notifications pop up
///   as toasts), `maxToasts` (`minMaxToasts` to `maxMaxToasts`), and
///   `defaultToastTimeout`, in ms (0 for until dismissed), for notifications
///   that don't ask for a timeout of their own.
///
/// Other settings live in `.settings/` too: `osk.json` and `osk-state.json`
/// (OskConfig, OskState) and `actions.json` (CustomActions).
Singleton {
    id: shellSettings

    // ---- Font ----

    readonly property string defaultFontFamily: "FiraCode Nerd Font"
    // Read once: fonts installed while the shell runs show up after a reload.
    readonly property var installedFontFamilies: Qt.fontFamilies()
    readonly property real minFontScale: 0.8
    readonly property real maxFontScale: 1.25

    readonly property string fontFamily: {
        let family = fontAdapter.fontFamily;
        return typeof family === "string" && shellSettings.installedFontFamilies.includes(family) ? family : shellSettings.defaultFontFamily;
    }
    readonly property int fontWeight: shellSettings.roundWeight(fontAdapter.fontWeight)
    readonly property real fontScale: {
        let scale = fontAdapter.fontScale;
        return typeof scale === "number" && isFinite(scale) ? Math.min(Math.max(scale, shellSettings.minFontScale), shellSettings.maxFontScale) : 1;
    }

    // To a multiple of 100 within 100-900; regular for anything else.
    function roundWeight(weight) {
        return typeof weight === "number" && isFinite(weight) ? Math.min(Math.max(Math.round(weight / 100) * 100, 100), 900) : 400;
    }

    function setFontFamily(family: string): void {
        fontAdapter.fontFamily = family === shellSettings.defaultFontFamily ? "" : family;
    }

    function setFontWeight(weight: int): void {
        fontAdapter.fontWeight = shellSettings.roundWeight(weight);
    }

    function setFontScale(scale: real): void {
        fontAdapter.fontScale = Math.min(Math.max(scale, shellSettings.minFontScale), shellSettings.maxFontScale);
    }

    function resetFont(): void {
        fontAdapter.fontFamily = "";
        fontAdapter.fontWeight = 400;
        fontAdapter.fontScale = 1;
    }

    // ---- Colours ----

    // The theme mode whose colours are shown and edited.
    readonly property string colorMode: ThemeMode.isDark ? ThemeMode.dark : ThemeMode.light
    // The valid colours of colorMode, by AppConstants property name.
    readonly property var colors: {
        let all = colorsAdapter.colors;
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
        let all = colorsAdapter.colors && typeof colorsAdapter.colors === "object" ? Object.assign({}, colorsAdapter.colors) : {};
        let saved = all[shellSettings.colorMode];
        let colors = saved && typeof saved === "object" ? Object.assign({}, saved) : {};
        change(colors);
        all[shellSettings.colorMode] = colors;
        colorsAdapter.colors = all;
    }

    // ---- Theme ----

    readonly property string defaultThemeMode: themeAdapter.defaultMode === ThemeMode.light ? ThemeMode.light : ThemeMode.dark

    function setDefaultThemeMode(mode: string): void {
        if ((mode === ThemeMode.dark || mode === ThemeMode.light) && mode !== shellSettings.defaultThemeMode) {
            themeAdapter.defaultMode = mode;
        }
    }

    // ---- Bar ----

    readonly property int defaultBarHeight: 42
    readonly property int minBarHeight: 32
    readonly property int maxBarHeight: 72
    readonly property int barHeight: {
        let height = barAdapter.height;
        return typeof height === "number" && isFinite(height) ? Math.round(Math.min(Math.max(height, shellSettings.minBarHeight), shellSettings.maxBarHeight)) : shellSettings.defaultBarHeight;
    }

    function setBarHeight(height: real): void {
        let clamped = Math.round(Math.min(Math.max(height, shellSettings.minBarHeight), shellSettings.maxBarHeight));
        if (clamped !== shellSettings.barHeight) {
            barAdapter.height = clamped;
        }
    }

    function widgetVisible(id: string): bool {
        let widgets = barAdapter.widgets;
        return !(widgets && typeof widgets === "object" && widgets[id] === false);
    }

    function setWidgetVisible(id: string, visible: bool): void {
        let widgets = barAdapter.widgets && typeof barAdapter.widgets === "object" && !Array.isArray(barAdapter.widgets) ? Object.assign({}, barAdapter.widgets) : {};
        if (visible) {
            delete widgets[id];
        } else {
            widgets[id] = false;
        }
        barAdapter.widgets = widgets;
    }

    function showAllBarWidgets(): void {
        barAdapter.widgets = {};
    }

    // ---- Notifications ----

    readonly property int defaultMaxToasts: 4
    readonly property int minMaxToasts: 1
    readonly property int maxMaxToasts: 10
    readonly property int defaultToastTimeoutMs: 6000
    readonly property int maxToastTimeoutMs: 30000

    readonly property bool doNotDisturb: notificationsAdapter.doNotDisturb === true
    readonly property int maxToasts: {
        let value = notificationsAdapter.maxToasts;
        return typeof value === "number" && isFinite(value) ? Math.min(Math.max(Math.round(value), shellSettings.minMaxToasts), shellSettings.maxMaxToasts) : shellSettings.defaultMaxToasts;
    }
    readonly property int defaultToastTimeout: {
        let value = notificationsAdapter.defaultToastTimeout;
        return typeof value === "number" && isFinite(value) ? Math.min(Math.max(Math.round(value), 0), shellSettings.maxToastTimeoutMs) : shellSettings.defaultToastTimeoutMs;
    }

    function setDoNotDisturb(enabled: bool): void {
        if (enabled !== shellSettings.doNotDisturb) {
            notificationsAdapter.doNotDisturb = enabled;
        }
    }

    function setMaxToasts(count: int): void {
        let clamped = Math.min(Math.max(Math.round(count), shellSettings.minMaxToasts), shellSettings.maxMaxToasts);
        if (clamped !== shellSettings.maxToasts) {
            notificationsAdapter.maxToasts = clamped;
        }
    }

    function setDefaultToastTimeout(ms: int): void {
        let clamped = Math.min(Math.max(Math.round(ms), 0), shellSettings.maxToastTimeoutMs);
        if (clamped !== shellSettings.defaultToastTimeout) {
            notificationsAdapter.defaultToastTimeout = clamped;
        }
    }

    // ---- Files ----

    FileView {
        id: fontFile
        path: Quickshell.shellPath("../.settings/font.json")
        // Loaded before anything is drawn, so the text doesn't switch from
        // the default font to the chosen one on startup.
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        // Sliders change these continuously; they're saved once the changes
        // stop.
        onAdapterUpdated: fontSaveTimer.restart()

        JsonAdapter {
            id: fontAdapter

            property string fontFamily: ""
            property real fontWeight: 400
            property real fontScale: 1
        }
    }

    Timer {
        id: fontSaveTimer
        interval: 500
        onTriggered: fontFile.writeAdapter()
    }

    FileView {
        id: colorsFile
        path: Quickshell.shellPath("../.settings/colors.json")
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: colorsSaveTimer.restart()

        JsonAdapter {
            id: colorsAdapter

            property var colors: ({})
        }
    }

    Timer {
        id: colorsSaveTimer
        interval: 500
        onTriggered: colorsFile.writeAdapter()
    }

    FileView {
        id: themeFile
        path: Quickshell.shellPath("../.settings/theme.json")
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: themeSaveTimer.restart()

        JsonAdapter {
            id: themeAdapter

            property string defaultMode: "dark"
        }
    }

    Timer {
        id: themeSaveTimer
        interval: 500
        onTriggered: themeFile.writeAdapter()
    }

    FileView {
        id: barFile
        path: Quickshell.shellPath("../.settings/bar.json")
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        // Sliders and switches change these continuously; they're saved once
        // the changes stop.
        onAdapterUpdated: barSaveTimer.restart()

        JsonAdapter {
            id: barAdapter

            property var height: 42
            property var widgets: ({})
        }
    }

    Timer {
        id: barSaveTimer
        interval: 500
        onTriggered: barFile.writeAdapter()
    }

    FileView {
        id: notificationsFile
        path: Quickshell.shellPath("../.settings/notifications.json")
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: notificationsSaveTimer.restart()

        JsonAdapter {
            id: notificationsAdapter

            property var doNotDisturb: false
            property var maxToasts: 4
            property var defaultToastTimeout: 6000
        }
    }

    Timer {
        id: notificationsSaveTimer
        interval: 500
        onTriggered: notificationsFile.writeAdapter()
    }
}
