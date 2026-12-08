pragma Singleton
import Quickshell
import QtQuick

// Keyboard navigation inside the open dropdown menu (see DropdownHints): a
// focused item, moved between spatially with the arrow keys and hjkl, letters
// (hand-picked mnemonics or auto-assigned ones) activating items. Tab only
// shows or hides the letters.
//
// Navigation is spatial rather than index-based because menu content is built
// from rows, 2-N column grids, nested buttons inside rows (a WindowActionButton
// in a DropdownMenuItem) and scrollable lists.
//
// The item list is collected from the menu's content tree and rebuilt on every
// key press, so content that changes while the menu is open (new Wi-Fi
// networks, expanded device lists) needs no bookkeeping.
Singleton {
    id: menuNavigation

    // The items collected by the last refresh(): the ones the keyboard can
    // reach now, and every item that has an action (even a disabled one), for
    // the key assignment.
    property var navItems: []
    property var keyItems: []
    // Every mnemonic in the menu (even on hidden items), so auto-assigned
    // letters never take one.
    property var mnemonicKeys: {}
    // Where the focused item was, to refocus the nearest item when it goes
    // away (e.g. an expanded list it was in gets collapsed).
    property point lastFocusCentre: Qt.point(0, 0)

    // Fallback for non-Latin layouts (e.g. Russian), where the typed text
    // isn't a letter key: XKB keycodes of the QWERTY letter keys.
    readonly property var qwertyKeycodes: {
        let keycodes = {};
        let rows = [["qwertyuiop", 24], ["asdfghjkl", 38], ["zxcvbnm", 52]];
        for (let [letters, firstKeycode] of rows) {
            for (let i = 0; i < letters.length; i++) {
                keycodes[firstKeycode + i] = letters[i];
            }
        }
        return keycodes;
    }

    function start(menu) {
        if (!menu) {
            return;
        }
        Dropdowns.navMenu = menu;
        Dropdowns.navFocusItem = null;
        Dropdowns.navLabelsShown = false;
        Dropdowns.navLabelItems = [];
        Dropdowns.navLabelKeys = [];
        menuNavigation.lastFocusCentre = Qt.point(0, 0);
        menuNavigation.refresh();
        // Later: a menu that has just been opened has only just been laid out,
        // so its items may have had no size yet.
        Qt.callLater(() => {
            if (Dropdowns.navMenu === menu) {
                menuNavigation.refresh();
            }
        });
    }

    function stop() {
        Dropdowns.navMenu = null;
        Dropdowns.navFocusItem = null;
        Dropdowns.navLabelsShown = false;
        Dropdowns.navLabelItems = [];
        Dropdowns.navLabelKeys = [];
        menuNavigation.navItems = [];
    }

    // The letter a key event stands for: its text, or the QWERTY letter of its
    // keycode on other layouts. "" for anything else.
    function letterOfKey(event) {
        let text = event.text.toLowerCase();
        if (text.length === 1 && text >= "a" && text <= "z") {
            return text;
        }
        let letter = menuNavigation.qwertyKeycodes[event.nativeScanCode];
        return letter !== undefined ? letter : "";
    }

    // A digit key event stands for; digits are the same on all layouts here.
    function digitOfKey(event) {
        let text = event.text;
        return text.length === 1 && text >= "0" && text <= "9" ? text : "";
    }

    // The menu's items: the ones that are reachable with the keyboard now
    // (`navItems`), and every visible item that has an action (`keyItems`) for
    // stable key assignment. Reading order.
    function collectItems() {
        let root = Dropdowns.navMenu ? Dropdowns.navMenu.navRoot : null;
        menuNavigation.keyItems = [];
        menuNavigation.mnemonicKeys = {};
        if (!root) {
            return [];
        }
        let items = [];
        let keyItems = [];
        let mnemonicKeys = {};
        function walk(item, visible) {
            let children = item.children;
            for (let i = 0; i < children.length; i++) {
                let child = children[i];
                let childVisible = visible && child.visible;
                if (child.actionable === true) {
                    // Mnemonics reserve their letter also while the item is
                    // hidden (e.g. hidden pages), so revealing it later doesn't
                    // take a letter from an auto-assigned item.
                    if (child.navKey) {
                        mnemonicKeys[child.navKey.toLowerCase()] = true;
                    }
                    if (childVisible && child.width > 0 && child.height > 0) {
                        keyItems.push(child);
                        if (child.navigable === true) {
                            items.push(child);
                        }
                    }
                }
                walk(child, childVisible);
            }
        }
        walk(root, true);
        menuNavigation.keyItems = keyItems;
        menuNavigation.mnemonicKeys = mnemonicKeys;
        return items;
    }

    function itemRect(item) {
        let root = Dropdowns.navMenu ? Dropdowns.navMenu.navRoot : null;
        if (!root || !item) {
            return null;
        }
        let point = item.mapToItem(root, 0, 0);
        return {
            x: point.x,
            y: point.y,
            width: item.width,
            height: item.height
        };
    }

    function rememberCentre(item) {
        let rect = menuNavigation.itemRect(item);
        if (rect) {
            menuNavigation.lastFocusCentre = Qt.point(rect.x + rect.width / 2, rect.y + rect.height / 2);
        }
    }

    function setFocus(item) {
        Dropdowns.navFocusItem = item;
        if (item) {
            menuNavigation.rememberCentre(item);
            menuNavigation.scrollIntoView(item);
        }
    }

    // Assigns every item with an action a key: its mnemonic where it has one,
    // otherwise an auto-assigned one from the bar hint keys (without hjkl,
    // which move the focus, and without the menu's mnemonics). Assignments are
    // sticky for as long as the menu is navigated, so a key keeps pointing at
    // the same action when items are enabled/disabled or new ones appear; new
    // items take the next free letters. The keys are always active; Tab only
    // shows or hides them. Runs out silently.
    function assignKeys() {
        let keyItems = menuNavigation.keyItems;
        let mnemonicKeys = menuNavigation.mnemonicKeys;
        let items = [];
        let keys = [];
        let usedKeys = {};

        function assign(item, key) {
            items.push(item);
            keys.push(key);
            usedKeys[key] = true;
        }

        // Mnemonics always own their letter.
        for (let item of keyItems) {
            if (item.navKey) {
                assign(item, item.navKey.toLowerCase());
            }
        }

        // Keep the letters of items that were already assigned, so a shortcut
        // keeps pointing at the same action.
        let previousItems = Dropdowns.navLabelItems;
        let previousKeys = Dropdowns.navLabelKeys;
        for (let i = 0; i < previousItems.length; i++) {
            let item = previousItems[i];
            let key = previousKeys[i];
            if (items.indexOf(item) >= 0 || keyItems.indexOf(item) < 0 || usedKeys[key] || mnemonicKeys[key]) {
                continue;
            }
            assign(item, key);
        }

        // New items take the next unused auto letters, in reading order.
        let autoKeys = [];
        for (let i = 0; i < Dropdowns.hintKeys.length; i++) {
            let key = Dropdowns.hintKeys.charAt(i);
            if (key !== "h" && key !== "j" && key !== "k" && key !== "l" && !mnemonicKeys[key]) {
                autoKeys.push(key);
            }
        }
        let autoIndex = 0;
        for (let item of keyItems) {
            if (items.indexOf(item) >= 0) {
                continue;
            }
            while (autoIndex < autoKeys.length && usedKeys[autoKeys[autoIndex]]) {
                autoIndex++;
            }
            if (autoIndex >= autoKeys.length) {
                break;
            }
            assign(item, autoKeys[autoIndex++]);
        }

        // Only reassign when it changed, so that the labels don't re-evaluate
        // on every key press.
        if (menuNavigation.sameArray(items, Dropdowns.navLabelItems) && menuNavigation.sameArray(keys, Dropdowns.navLabelKeys)) {
            return;
        }
        Dropdowns.navLabelItems = items;
        Dropdowns.navLabelKeys = keys;
    }

    function sameArray(lhs, rhs) {
        if (lhs.length !== rhs.length) {
            return false;
        }
        for (let i = 0; i < lhs.length; i++) {
            if (lhs[i] !== rhs[i]) {
                return false;
            }
        }
        return true;
    }

    // Collects the items and makes sure the focus is on one of them. The focus
    // is gone when its item went away (e.g. its list got collapsed); the item
    // nearest to where it was takes over.
    function refresh() {
        menuNavigation.navItems = menuNavigation.collectItems();
        menuNavigation.assignKeys();
        let focus = Dropdowns.navFocusItem;
        if (focus !== null && menuNavigation.navItems.indexOf(focus) >= 0) {
            menuNavigation.rememberCentre(focus);
            return menuNavigation.navItems;
        }
        let target = null;
        if (menuNavigation.navItems.length > 0) {
            if (focus === null) {
                target = menuNavigation.navItems[0];
            } else {
                let best = Infinity;
                for (let item of menuNavigation.navItems) {
                    let rect = menuNavigation.itemRect(item);
                    if (!rect) {
                        continue;
                    }
                    let dx = rect.x + rect.width / 2 - menuNavigation.lastFocusCentre.x;
                    let dy = rect.y + rect.height / 2 - menuNavigation.lastFocusCentre.y;
                    let distance = dx * dx + dy * dy;
                    if (distance < best) {
                        best = distance;
                        target = item;
                    }
                }
            }
        }
        menuNavigation.setFocus(target);
        return menuNavigation.navItems;
    }

    // Spatial movement between item centres, without wrap-around.
    function move(direction) {
        let items = menuNavigation.refresh();
        let focus = Dropdowns.navFocusItem;
        let from = menuNavigation.itemRect(focus);
        if (!focus || !from) {
            return;
        }
        let fx = from.x + from.width / 2;
        let fy = from.y + from.height / 2;

        if (direction === "left" || direction === "right") {
            // Candidates in the same visual row (their vertical extent contains
            // the focused centre): grids, tab rows, a row and its buttons.
            let best = null;
            let bestDistance = Infinity;
            for (let item of items) {
                if (item === focus) {
                    continue;
                }
                let rect = menuNavigation.itemRect(item);
                if (!rect || fy < rect.y || fy > rect.y + rect.height) {
                    continue;
                }
                let cx = rect.x + rect.width / 2;
                if (direction === "left" ? cx >= fx : cx <= fx) {
                    continue;
                }
                let distance = Math.abs(cx - fx);
                if (distance < bestDistance) {
                    bestDistance = distance;
                    best = item;
                }
            }
            if (best !== null) {
                menuNavigation.setFocus(best);
            }
            return;
        }

        // Up/down: the nearest row whose centres are beyond the focused row's
        // edge, then the item closest by x within it. The tolerance keeps items
        // of one visual row together even if their heights differ.
        let candidates = [];
        let nearestDistance = Infinity;
        for (let item of items) {
            if (item === focus) {
                continue;
            }
            let rect = menuNavigation.itemRect(item);
            if (!rect) {
                continue;
            }
            let cy = rect.y + rect.height / 2;
            let distance;
            if (direction === "down") {
                if (cy <= from.y + from.height) {
                    continue;
                }
                distance = cy - (from.y + from.height);
            } else {
                if (cy >= from.y) {
                    continue;
                }
                distance = from.y - cy;
            }
            candidates.push({
                item: item,
                x: rect.x + rect.width / 2,
                distance: distance
            });
            nearestDistance = Math.min(nearestDistance, distance);
        }
        let best = null;
        let bestDistance = Infinity;
        for (let candidate of candidates) {
            if (candidate.distance > nearestDistance + from.height / 2) {
                continue;
            }
            let distance = Math.abs(candidate.x - fx);
            if (distance < bestDistance) {
                bestDistance = distance;
                best = candidate.item;
            }
        }
        if (best !== null) {
            menuNavigation.setFocus(best);
        }
    }

    // Runs the item's action. The focus stays on it while the menu stays open;
    // items that close the menu end navigation through DropdownMenu.closeMenu.
    function activate(item) {
        // Disabled items (e.g. + at 100%) still have a key, but activating it
        // does nothing.
        if (!item || item.navigable !== true || typeof item.action !== "function") {
            return;
        }
        item.action();
        if (Dropdowns.navMenu !== null && Dropdowns.navFocusItem === item) {
            // Later: the action may have changed the content's layout.
            Qt.callLater(() => {
                if (Dropdowns.navMenu !== null && Dropdowns.navFocusItem === item) {
                    menuNavigation.scrollIntoView(item);
                }
            });
        }
    }

    // Scrolls every Flickable the item is inside (innermost first), so that
    // the focused item is visible: ScrollingMenuList, NotificationList's list
    // and the menu's own Flickable.
    function scrollIntoView(item) {
        if (!item) {
            return;
        }
        let ancestor = item.parent;
        while (ancestor) {
            // Duck-typed: Flickable has contentY and a contentItem (Text also
            // has contentHeight, but no contentY).
            if (ancestor.contentY !== undefined && ancestor.contentHeight !== undefined && ancestor.contentItem !== undefined) {
                let point = item.mapToItem(ancestor.contentItem, 0, 0);
                let bottom = point.y + item.height;
                if (point.y < ancestor.contentY) {
                    ancestor.contentY = point.y;
                } else if (bottom > ancestor.contentY + ancestor.height) {
                    ancestor.contentY = bottom - ancestor.height;
                }
            }
            ancestor = ancestor.parent;
        }
    }

    // Shows or hides the item letters. The keys themselves are always active
    // (see assignKeys), so this only changes what is drawn.
    function toggleLabels() {
        Dropdowns.navLabelsShown = !Dropdowns.navLabelsShown;
    }

    // Handles a key while navigating. Returns whether the menu should close.
    function handleKey(event) {
        if (Dropdowns.navMenu === null) {
            return false;
        }
        menuNavigation.refresh();
        switch (event.key) {
        case Qt.Key_Escape:
            return true;
        case Qt.Key_Left:
        case Qt.Key_H:
            menuNavigation.move("left");
            return false;
        case Qt.Key_Right:
        case Qt.Key_L:
            menuNavigation.move("right");
            return false;
        case Qt.Key_Up:
        case Qt.Key_K:
            menuNavigation.move("up");
            return false;
        case Qt.Key_Down:
        case Qt.Key_J:
            menuNavigation.move("down");
            return false;
        case Qt.Key_Tab:
        case Qt.Key_Backtab:
            menuNavigation.toggleLabels();
            return false;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Space:
            menuNavigation.activate(Dropdowns.navFocusItem);
            return false;
        }

        let key = menuNavigation.letterOfKey(event);
        if (key === "") {
            return false;
        }
        // Keys are assigned for every item with an action (see assignKeys), so
        // they work whether or not the letters are shown.
        let index = Dropdowns.navLabelKeys.indexOf(key);
        let item = index >= 0 ? Dropdowns.navLabelItems[index] : null;
        if (item) {
            menuNavigation.activate(item);
        }
        return false;
    }
}
