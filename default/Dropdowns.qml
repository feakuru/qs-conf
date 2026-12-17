pragma Singleton
import Quickshell

// Tracks which dropdown (or launcher) is open, so that opening one closes the
// others.
Singleton {
    property var current: null
    // The loaded content of the open dropdown menu (see DropdownPopup), for
    // MenuNavigation.
    property var popupContent: null
    // Whether the pointer is over the shared dropdown popup.
    property bool popupHovered: false
    // Every existing DropdownMenu; they add and remove themselves.
    property var menus: []
    // Menus that show a key label (see DropdownHints): the menu at index i is
    // toggled with hintKeys[i]. Empty while the labels are hidden.
    property var hintedMenus: []
    readonly property string hintKeys: "asdfghjklqwertyuiopzxcvbnm"
    // Menus that show a digit label (the window pills), left to right: the menu
    // at index i is toggled with digitHintKeys[i]. Empty while hidden.
    property var digitHintedMenus: []
    readonly property string digitHintKeys: "1234567890"
    // Whether DropdownHints shows the bar hints (then the scrolling bar lists
    // show their scroll keys too, see BarScrollArea).
    property bool barHintsShown: false

    // Keyboard navigation (see MenuNavigation): the DropdownMenu being
    // navigated, or null; the focused item, or null.
    property var navMenu: null
    property var navFocusItem: null
    // Whether the items show their key letters. The keys themselves work
    // whether or not they are shown; Tab only toggles this.
    property bool navLabelsShown: false
    // Parallel arrays: the item at index i is activated with navLabelKeys[i]
    // (hand-picked mnemonics and auto-assigned letters). Cleared when the
    // menu closes.
    property var navLabelItems: []
    property var navLabelKeys: []
}
