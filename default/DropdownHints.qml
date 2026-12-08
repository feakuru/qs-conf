import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Keyboard access to the dropdown menus, meant to be bound to a compositor
// shortcut (`qs ipc call dropdownHints toggle`). Two modes:
//
// - "hints": every visible DropdownMenu with showsHint shows a letter (top bar
//   first, each bar left to right), and every showsDigitHint menu (the window
//   pills) shows a digit. Pressing a key opens that menu and switches to
//   "menu" mode; pressing the key of the already open menu closes it.
// - "menu": the open menu is navigated with the keyboard (see
//   MenuNavigation.qml): arrows and hjkl move the focus, Enter or Space
//   activates the focused item, every item's letter activates it, Tab shows or
//   hides the letters, and Escape closes the menu. Calling `toggle` again shows
//   the bar hints instead (the menu stays open).
//
// Keys are read by a tiny, transparent and click-through overlay window with
// exclusive keyboard focus, because popups can't reliably get keyboard focus.
PanelWindow {
    id: dropdownHints

    property string mode: ""

    visible: mode !== ""

    // The visible bar menus matching `predicate`, top bar first, each bar left
    // to right.
    function visibleMenus(predicate) {
        return Dropdowns.menus.filter(menu => menu.visible && predicate(menu)).map(menu => ({
                    menu: menu,
                    x: menu.mapToItem(null, 0, 0).x
                })).sort((lhs, rhs) => (lhs.menu.opensUpward - rhs.menu.opensUpward) || (lhs.x - rhs.x)).map(entry => entry.menu);
    }

    function showHints() {
        // Launchers and prompts need the keyboard themselves.
        if (Dropdowns.current && !Dropdowns.menus.includes(Dropdowns.current)) {
            Dropdowns.current = null;
        }
        // Before stopping the navigation, so that its end doesn't hide the
        // overlay (the shortcuts run on the same key press).
        dropdownHints.mode = "hints";
        MenuNavigation.stop();
        Dropdowns.hintedMenus = dropdownHints.visibleMenus(menu => menu.showsHint).slice(0, Dropdowns.hintKeys.length);
        Dropdowns.digitHintedMenus = dropdownHints.visibleMenus(menu => menu.showsDigitHint).slice(0, Dropdowns.digitHintKeys.length);
        keyHandler.forceActiveFocus();
    }

    function endHints() {
        Dropdowns.hintedMenus = [];
        Dropdowns.digitHintedMenus = [];
        if (dropdownHints.mode === "hints") {
            dropdownHints.mode = "";
        }
    }

    function startNavigating(menu) {
        Dropdowns.hintedMenus = [];
        Dropdowns.digitHintedMenus = [];
        dropdownHints.mode = "menu";
        MenuNavigation.start(menu);
        keyHandler.forceActiveFocus();
    }

    // Implements the state table of what `toggle` does in each mode.
    function toggleNavigation() {
        if (dropdownHints.mode === "hints") {
            dropdownHints.endHints();
            return;
        }
        if (dropdownHints.mode === "menu") {
            dropdownHints.showHints();
            return;
        }
        let menu = Dropdowns.current;
        if (menu && menu.menuVisible && Dropdowns.menus.includes(menu)) {
            // A menu opened with the mouse or touch: navigate it.
            dropdownHints.startNavigating(menu);
            return;
        }
        dropdownHints.showHints();
    }

    // The menu whose hint key the event is, or null.
    function hintMenu(event) {
        let letter = MenuNavigation.letterOfKey(event);
        if (letter !== "") {
            let index = Dropdowns.hintKeys.indexOf(letter);
            if (index >= 0 && index < Dropdowns.hintedMenus.length) {
                return Dropdowns.hintedMenus[index];
            }
        }
        let digit = MenuNavigation.digitOfKey(event);
        if (digit !== "") {
            let index = Dropdowns.digitHintKeys.indexOf(digit);
            if (index >= 0 && index < Dropdowns.digitHintedMenus.length) {
                return Dropdowns.digitHintedMenus[index];
            }
        }
        return null;
    }

    IpcHandler {
        target: "dropdownHints"

        function toggle(): void {
            dropdownHints.toggleNavigation();
        }
    }

    Connections {
        target: Dropdowns

        function onCurrentChanged() {
            if (dropdownHints.mode === "hints" && Dropdowns.current && !Dropdowns.menus.includes(Dropdowns.current)) {
                dropdownHints.endHints();
            }
        }

        // The menu closed (or navigation stopped): no more keyboard mode.
        function onNavMenuChanged() {
            if (dropdownHints.mode === "menu" && Dropdowns.navMenu === null) {
                dropdownHints.mode = "";
            }
        }
    }

    anchors {
        top: true
        left: true
    }
    implicitWidth: 1
    implicitHeight: 1
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    surfaceFormat.opaque: false
    color: "transparent"
    mask: Region {}

    ShellPrompt {
        window: dropdownHints
    }

    Item {
        id: keyHandler
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            event.accepted = true;
            if (dropdownHints.mode === "menu") {
                if (MenuNavigation.handleKey(event) && Dropdowns.navMenu) {
                    Dropdowns.navMenu.closeMenu();
                }
                return;
            }
            if (dropdownHints.mode !== "hints") {
                return;
            }
            if (event.key === Qt.Key_Escape) {
                dropdownHints.endHints();
                if (Dropdowns.current) {
                    Dropdowns.current = null;
                }
                return;
            }
            let menu = dropdownHints.hintMenu(event);
            if (menu === null) {
                return;
            }
            if (menu.menuVisible) {
                dropdownHints.endHints();
                menu.closeMenu();
                return;
            }
            menu.openMenu();
            dropdownHints.startNavigating(menu);
        }
    }
}
