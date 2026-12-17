import QtQuick
import Quickshell

// A bar button that opens a popup menu attached to it.
//
// Clicking the button toggles the menu, unless toggleOnClick is unset, in
// which case the user opens and closes it via openMenu/closeMenu/toggleMenu.
//
// The menu closes when:
// - the button is clicked again (with toggleOnClick),
// - the mouse leaves the menu (after a short grace period, and only if it was
//   inside the menu at some point, so a menu that was opened but never visited
//   stays open; never once the button or menu has been touched while open,
//   see touchUsed),
// - another dropdown is opened.
//
// There is deliberately no click-outside dismissal: it needs a
// HyprlandFocusGrab, and with one active the popup received no pointer input
// at all (no hover, and clicks inside the menu counted as outside), even when
// the grab was only started after the popup's window was shown.
BarButton {
    id: dropdown

    property real menuWidth: 300
    property bool opensUpward: false
    // Declared by each menu; only instantiated while the menu is open (see
    // DropdownPopup). Its root should be a ColumnLayout.
    property Component menuComponent: null
    readonly property bool isDropdownMenu: true
    readonly property bool menuVisible: Dropdowns.current === dropdown
    readonly property Item navRoot: Dropdowns.popupContent
    property int closeOnLeaveDelay: 600
    property bool toggleOnClick: true
    // Whether DropdownHints gives this menu a letter key label.
    property bool showsHint: true
    // Whether DropdownHints gives this menu a digit key label instead (the
    // window pills: their number changes with the windows, which would shift
    // the letters of all the menus to their right).
    property bool showsDigitHint: false

    function openMenu() {
        dropdown.pointerVisitedMenu = false;
        Dropdowns.current = dropdown;
    }

    function closeMenu() {
        // Mouse-leave, another menu opening and prompts taking Dropdowns.current
        // all end keyboard navigation of this menu.
        if (Dropdowns.navMenu === dropdown) {
            MenuNavigation.stop();
        }
        closeOnLeaveTimer.stop();
        dropdown.touchUsed = false;
        if (Dropdowns.current === dropdown) {
            Dropdowns.current = null;
        }
    }

    function toggleMenu() {
        if (dropdown.menuVisible) {
            dropdown.closeMenu();
        } else {
            dropdown.openMenu();
        }
    }

    onClicked: {
        if (dropdown.toggleOnClick) {
            dropdown.toggleMenu();
        }
    }

    // This menu's key label: its letter from Dropdowns.hintedMenus or its digit
    // from Dropdowns.digitHintedMenus, or "" while no label is shown.
    readonly property string hintKey: {
        let index = Dropdowns.hintedMenus.indexOf(dropdown);
        if (index >= 0 && index < Dropdowns.hintKeys.length) {
            return Dropdowns.hintKeys.charAt(index);
        }
        index = Dropdowns.digitHintedMenus.indexOf(dropdown);
        if (index >= 0 && index < Dropdowns.digitHintKeys.length) {
            return Dropdowns.digitHintKeys.charAt(index);
        }
        return "";
    }

    Component.onCompleted: Dropdowns.menus = Dropdowns.menus.concat([dropdown])
    Component.onDestruction: {
        // E.g. a window's menu, when the window closes while it's open.
        if (Dropdowns.navMenu === dropdown) {
            MenuNavigation.stop();
        }
        if (Dropdowns.current === dropdown) {
            Dropdowns.current = null;
        }
        Dropdowns.menus = Dropdowns.menus.filter(menu => menu !== dropdown);
        Dropdowns.hintedMenus = Dropdowns.hintedMenus.filter(menu => menu !== dropdown);
        Dropdowns.digitHintedMenus = Dropdowns.digitHintedMenus.filter(menu => menu !== dropdown);
    }

    Rectangle {
        anchors.centerIn: parent
        z: 1
        visible: dropdown.hintKey !== ""
        width: Math.max(height, hintText.implicitWidth + 10)
        height: hintText.implicitHeight + 4
        radius: 4
        color: AppConstants.solidBgColor
        border.width: 2
        border.color: AppConstants.indicatorOnColor

        StyledText {
            id: hintText
            font.pixelSize: AppConstants.fontSize(18)
            bold: true
            text: dropdown.hintKey.toUpperCase()
        }
    }

    property bool pointerVisitedMenu: false
    readonly property bool pointerInside: (Dropdowns.current === dropdown && Dropdowns.popupHovered) || dropdown.toggleMouseAreaContainsMouse

    // Qt Quick turns the first touch point into synthetic hover events that
    // claim to come from the core pointer device (so HoverHandler's
    // acceptedDevices can't filter them out), and that hover ends after the
    // finger lifts. Without this flag, every tap inside the menu would count as
    // "the mouse visited and left", and the menu would close shortly after it.
    // Set on a touch press on the button or in the menu; reset when the menu
    // closes.
    property bool touchUsed: false

    onTouchUsedChanged: {
        if (dropdown.touchUsed) {
            closeOnLeaveTimer.stop();
        }
    }

    onPointerInsideChanged: {
        if (!dropdown.menuVisible) {
            return;
        }
        if (dropdown.pointerInside) {
            closeOnLeaveTimer.stop();
        } else if (dropdown.pointerVisitedMenu && !dropdown.touchUsed) {
            closeOnLeaveTimer.restart();
        }
    }

    // A HoverHandler is "hovered" while a finger is pressed on its item, even
    // when a child MouseArea has grabbed the touch. PointHandler/TapHandler
    // would not work here: they ignore points that a child already grabbed.
    HoverHandler {
        acceptedDevices: PointerDevice.TouchScreen
        onHoveredChanged: {
            if (hovered) {
                dropdown.touchUsed = true;
            }
        }
    }

    Timer {
        id: closeOnLeaveTimer
        interval: dropdown.closeOnLeaveDelay
        onTriggered: dropdown.closeMenu()
    }

    Connections {
        target: Dropdowns
        function onCurrentChanged() {
            // menuVisible is derived from Dropdowns.current now, so check
            // membership in Dropdowns.menus instead of relying on it.
            if (Dropdowns.current !== dropdown) {
                dropdown.closeMenu();
            }
        }
    }
}
