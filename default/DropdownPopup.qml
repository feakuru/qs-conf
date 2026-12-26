import QtQuick
import QtQuick.Controls
import Quickshell

// The single popup window used by every DropdownMenu. Only the open menu's
// `menuComponent` is instantiated, so hidden menus cost no popup windows or
// QML items. The menu itself is `Dropdowns.current`.
PopupWindow {
    id: dropdownPopup

    readonly property var activeMenu: Dropdowns.current && Dropdowns.current.isDropdownMenu === true ? Dropdowns.current : null
    // Kept after closing so the (hidden) popup always has an anchor item.
    property var anchorMenu: null

    onActiveMenuChanged: {
        if (activeMenu !== null) {
            anchorMenu = activeMenu;
        }
    }
    onVisibleChanged: {
        if (!visible) {
            Dropdowns.popupHovered = false;
        }
    }

    visible: activeMenu !== null
    color: AppConstants.solidBgColor

    anchor {
        item: dropdownPopup.anchorMenu
        // Centred on the button, below it (or above it for bottom bars).
        edges: dropdownPopup.activeMenu && dropdownPopup.activeMenu.opensUpward ? Edges.Top : Edges.Bottom
        gravity: dropdownPopup.activeMenu && dropdownPopup.activeMenu.opensUpward ? Edges.Top : Edges.Bottom
        adjustment: PopupAdjustment.SlideX | PopupAdjustment.ResizeY
    }

    // The menu's width, or wider if its rows ask for more (e.g. a
    // UsageMenuItem with `fitsLabel`), but no wider than the screen.
    readonly property real contentWidth: menuLoader.item ? menuLoader.item.implicitWidth + (dropdownMenuScrollBar.policy === ScrollBar.AlwaysOn ? dropdownMenuScrollBar.width : 0) : 0
    implicitWidth: activeMenu ? Math.ceil(Math.min(Math.max(activeMenu.menuWidth, contentWidth), screen ? screen.width : Infinity)) : 1
    // Rounded up: windows have whole-pixel sizes, and rounding down would
    // make the content overflow by a fraction and show the scrollbar.
    implicitHeight: Math.max(1, Math.ceil(menuLoader.item ? menuLoader.item.implicitHeight : 0))

    Item {
        anchors.fill: parent

        // Sits on the ancestor of all menu content. Qt stops delivering hover
        // to ancestors as soon as a descendant accepts it, which hover-enabled
        // MouseAreas and Controls do, so menu content must track hover with
        // HoverHandlers (which don't accept) instead.
        HoverHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            // This doesn't keep touch out: synthetic hover from touch is
            // reported by the core pointer device (see touchUsed).
            onHoveredChanged: {
                Dropdowns.popupHovered = hovered;
                if (hovered && Dropdowns.current && Dropdowns.current.isDropdownMenu) {
                    Dropdowns.current.pointerVisitedMenu = true;
                }
            }
        }

        // Touch users close the menu with its button instead. See the
        // button's touch HoverHandler for why this is a HoverHandler.
        HoverHandler {
            acceptedDevices: PointerDevice.TouchScreen
            onHoveredChanged: {
                if (hovered && Dropdowns.current && Dropdowns.current.isDropdownMenu) {
                    Dropdowns.current.touchUsed = true;
                }
            }
        }

        Flickable {
            id: dropdownMenuFlickable
            anchors.fill: parent
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentWidth: width
            contentHeight: menuLoader.item ? menuLoader.item.implicitHeight : 0

            ScrollBar.vertical: ScrollBar {
                id: dropdownMenuScrollBar
                // Hover-enabled controls swallow hover events, which would
                // hide the pointer from dropdownMenuHover.
                hoverEnabled: false
                policy: dropdownMenuFlickable.contentHeight > dropdownMenuFlickable.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
            }

            Loader {
                id: menuLoader
                width: dropdownMenuFlickable.width - (dropdownMenuScrollBar.policy === ScrollBar.AlwaysOn ? dropdownMenuScrollBar.width : 0)
                height: item ? item.implicitHeight : 0
                sourceComponent: dropdownPopup.activeMenu ? dropdownPopup.activeMenu.menuComponent : null

                onLoaded: {
                    if (item) {
                        item.width = Qt.binding(() => menuLoader.width);
                    }
                }
                onItemChanged: Dropdowns.popupContent = item
            }
        }
    }
}
