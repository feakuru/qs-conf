pragma Singleton
import Quickshell
import QtQuick

// SettingsWindow's standard keyboard focus and key hints, separate from
// MenuNavigation (which navigates dropdown menus). Controls are reachable with
// Tab/Shift+Tab and Enter/Space/arrows; Ctrl+. toggles the letter badges, and
// pressing a badge activates that control unless a text field has focus.
Singleton {
    id: settingsKeyboard

    // True while the settings window's content is loaded (see SettingsWindow).
    property bool active: false
    // The loaded content root (item tree to collect controls from).
    property var root: null
    // Whether the corner key badges are shown (Ctrl+.).
    property bool labelsShown: false
    // Bumped whenever the content tree may have changed, so isSettingsItem
    // bindings re-evaluate (parent links aren't reactive during construction).
    property int revision: 0

    // Controls reachable now, and the key assignment for those with a label.
    property var keyItems: []
    property var labelItems: []
    property var labelKeys: []
    property var mnemonicKeys: {}

    readonly property string autoKeys: Dropdowns.hintKeys + Dropdowns.digitHintKeys + ",./;'[]-="

    function start(item) {
        settingsKeyboard.active = true;
        settingsKeyboard.root = item;
        settingsKeyboard.revision++;
        settingsKeyboard.labelsShown = false;
        settingsKeyboard.keyItems = [];
        settingsKeyboard.labelItems = [];
        settingsKeyboard.labelKeys = [];
        settingsKeyboard.mnemonicKeys = {};
        settingsKeyboard.refresh();
        // Later: a newly opened window has only just been laid out.
        Qt.callLater(() => {
            if (settingsKeyboard.active && settingsKeyboard.root === item) {
                settingsKeyboard.refresh();
            }
        });
    }

    function stop() {
        settingsKeyboard.active = false;
        settingsKeyboard.root = null;
        settingsKeyboard.revision++;
        settingsKeyboard.labelsShown = false;
        settingsKeyboard.keyItems = [];
        settingsKeyboard.labelItems = [];
        settingsKeyboard.labelKeys = [];
        settingsKeyboard.mnemonicKeys = {};
    }

    function toggleLabels() {
        if (!settingsKeyboard.active) {
            return;
        }
        settingsKeyboard.labelsShown = !settingsKeyboard.labelsShown;
        settingsKeyboard.refresh();
    }

    // Whether `item` is inside the settings window's content tree. Keeps rows
    // in dropdown menus (which are also openable while settings is up) from
    // taking part in settings keyboard focus.
    function contains(item) {
        let r = settingsKeyboard.root;
        if (!r || !item) {
            return false;
        }
        let current = item.parent;
        while (current) {
            if (current === r) {
                return true;
            }
            current = current.parent;
        }
        return false;
    }

    function isSettingsItem(item) {
        let revision = settingsKeyboard.revision;
        return revision >= 0 && settingsKeyboard.active && settingsKeyboard.contains(item);
    }

    // Collects the controls in the content tree that have settingsFocusable
    // set, in reading order. Hidden and zero-sized items are skipped.
    function collectItems() {
        let r = settingsKeyboard.root;
        let keyItems = [];
        let mnemonicKeys = {};
        if (!r) {
            settingsKeyboard.keyItems = [];
            settingsKeyboard.mnemonicKeys = {};
            return;
        }
        function walk(item, visible) {
            let children = item.children;
            for (let i = 0; i < children.length; i++) {
                let child = children[i];
                let childVisible = visible && child.visible;
                if (child.settingsFocusable === true) {
                    if (child.navKey) {
                        mnemonicKeys[child.navKey.toLowerCase()] = true;
                    }
                    if (childVisible && child.width > 0 && child.height > 0) {
                        keyItems.push(child);
                    }
                }
                walk(child, childVisible);
            }
        }
        walk(r, true);
        settingsKeyboard.keyItems = keyItems;
        settingsKeyboard.mnemonicKeys = mnemonicKeys;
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

    // Assigns every control a single-character key: its mnemonic where it has
    // one, otherwise an auto-assigned one. Assignments are sticky while the
    // window stays open, so a control keeps its key when items appear or go
    // away. Runs out silently.
    function assignKeys() {
        let keyItems = settingsKeyboard.keyItems;
        let mnemonicKeys = settingsKeyboard.mnemonicKeys;
        let items = [];
        let keys = [];
        let usedKeys = {};

        function assign(item, key) {
            items.push(item);
            keys.push(key);
            usedKeys[key] = true;
        }

        for (let item of keyItems) {
            if (item.navKey) {
                assign(item, item.navKey.toLowerCase());
            }
        }

        let previousItems = settingsKeyboard.labelItems;
        let previousKeys = settingsKeyboard.labelKeys;
        for (let i = 0; i < previousItems.length; i++) {
            let item = previousItems[i];
            let key = previousKeys[i];
            if (items.indexOf(item) >= 0 || keyItems.indexOf(item) < 0 || usedKeys[key] || mnemonicKeys[key]) {
                continue;
            }
            assign(item, key);
        }

        let autoKeys = settingsKeyboard.autoKeys;
        let autoIndex = 0;
        for (let item of keyItems) {
            if (items.indexOf(item) >= 0) {
                continue;
            }
            while (autoIndex < autoKeys.length && (usedKeys[autoKeys[autoIndex]] || mnemonicKeys[autoKeys[autoIndex]])) {
                autoIndex++;
            }
            if (autoIndex >= autoKeys.length) {
                break;
            }
            assign(item, autoKeys[autoIndex++]);
        }

        if (settingsKeyboard.sameArray(items, settingsKeyboard.labelItems) && settingsKeyboard.sameArray(keys, settingsKeyboard.labelKeys)) {
            return;
        }
        settingsKeyboard.labelItems = items;
        settingsKeyboard.labelKeys = keys;
    }

    function refresh() {
        if (!settingsKeyboard.active) {
            return;
        }
        settingsKeyboard.revision++;
        settingsKeyboard.collectItems();
        settingsKeyboard.assignKeys();
    }

    // The key an event stands for while key hints are shown. Modifiers aren't
    // hint keys. Letters also work on non-Latin layouts via their QWERTY
    // keycodes.
    function keyOfEvent(event) {
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) {
            return "";
        }
        let text = event.text.toLowerCase();
        if (text.length === 1 && settingsKeyboard.autoKeys.indexOf(text) >= 0) {
            return text;
        }
        let letter = MenuNavigation.qwertyKeycodes[event.nativeScanCode];
        if (letter !== undefined && settingsKeyboard.autoKeys.indexOf(letter) >= 0) {
            return letter;
        }
        return "";
    }

    // The item that currently has the active focus, found in the content tree
    // (QsWindow has no activeFocusItem property).
    function focusedItem() {
        let r = settingsKeyboard.root;
        if (!r) {
            return null;
        }
        function find(item) {
            // Descendants first: with nested focus items the deepest one is
            // the actual input target.
            let children = item.children;
            if (children) {
                for (let i = 0; i < children.length; i++) {
                    let found = find(children[i]);
                    if (found) {
                        return found;
                    }
                }
            }
            if (item.activeFocus === true) {
                return item;
            }
            return null;
        }
        return find(r);
    }

    // Whether the focus is in a text field (where typing must win over hints).
    function isTextInputFocused() {
        let current = settingsKeyboard.focusedItem();
        while (current) {
            if (current.cursorPosition !== undefined && current.selectedText !== undefined) {
                return true;
            }
            current = current.parent;
        }
        return false;
    }

    // Focuses the first control in the current page (used when opening the
    // window and when switching sections).
    function focusFirst() {
        settingsKeyboard.refresh();
        if (settingsKeyboard.keyItems.length > 0) {
            let item = settingsKeyboard.keyItems[0];
            item.forceActiveFocus(Qt.ShortcutFocusReason);
            settingsKeyboard.scrollIntoView(item);
            return true;
        }
        if (settingsKeyboard.root) {
            settingsKeyboard.root.forceActiveFocus(Qt.ShortcutFocusReason);
        }
        return false;
    }

    // Scrolls the visible page's Flickable/ListView by a viewport without
    // moving the keyboard focus (PageUp/PageDown). Returns whether anything
    // could be scrolled.
    function scrollVisiblePage(direction) {
        let r = settingsKeyboard.root;
        if (!r) {
            return false;
        }
        let candidates = [];
        function walk(item, visible) {
            let children = item.children;
            if (!children) {
                return;
            }
            for (let i = 0; i < children.length; i++) {
                let child = children[i];
                let childVisible = visible && child.visible;
                if (childVisible && child.contentY !== undefined && child.contentHeight !== undefined && child.contentItem !== undefined && child.height > 0 && child.contentHeight > child.height + 1) {
                    candidates.push(child);
                }
                walk(child, childVisible);
            }
        }
        walk(r, true);
        if (candidates.length === 0) {
            return false;
        }
        let target = candidates[0];
        let bestArea = target.width * target.height;
        for (let candidate of candidates) {
            let area = candidate.width * candidate.height;
            if (area > bestArea) {
                bestArea = area;
                target = candidate;
            }
        }
        let maxY = Math.max(0, target.contentHeight - target.height);
        target.contentY = Math.min(maxY, Math.max(0, target.contentY + direction * target.height));
        return true;
    }

    // Runs the key hint for the event if there is one. Returns whether it was
    // consumed.
    function handleKey(event) {
        if (!settingsKeyboard.active || !settingsKeyboard.labelsShown) {
            return false;
        }
        if (settingsKeyboard.isTextInputFocused()) {
            return false;
        }
        let key = settingsKeyboard.keyOfEvent(event);
        if (key === "") {
            return false;
        }
        settingsKeyboard.refresh();
        let index = settingsKeyboard.labelKeys.indexOf(key);
        if (index < 0) {
            return false;
        }
        let item = settingsKeyboard.labelItems[index];
        if (!item) {
            return false;
        }
        settingsKeyboard.activate(item);
        return true;
    }

    // Activates an item: actionables run their action, sliders/lists just get
    // the focus (arrows then operate them).
    function activate(item) {
        if (!item || item.settingsFocusable !== true) {
            return;
        }
        item.forceActiveFocus(Qt.ShortcutFocusReason);
        if (typeof item.action === "function") {
            item.action();
        }
        Qt.callLater(() => {
            if (settingsKeyboard.active && settingsKeyboard.labelsShown) {
                settingsKeyboard.refresh();
            }
        });
    }

    // Moves the focus between siblings that set settingsGroupNavigation (tabs
    // and the sidebar), in the pressed direction, and selects the new item.
    function moveInGroup(item, key) {
        let r = settingsKeyboard.root;
        if (!item || !item.parent || !r) {
            return false;
        }
        let siblings = item.parent.children;
        function rectOf(candidate) {
            let point = candidate.mapToItem(r, 0, 0);
            return {
                x: point.x,
                y: point.y,
                width: candidate.width,
                height: candidate.height
            };
        }
        let from = rectOf(item);
        let fx = from.x + from.width / 2;
        let fy = from.y + from.height / 2;
        let candidates = [];
        for (let i = 0; i < siblings.length; i++) {
            let sibling = siblings[i];
            if (sibling === item || sibling.settingsFocusable !== true || sibling.settingsGroupNavigation !== true || !sibling.visible) {
                continue;
            }
            let rect = rectOf(sibling);
            if (rect.width <= 0 || rect.height <= 0) {
                continue;
            }
            candidates.push({
                item: sibling,
                rect: rect
            });
        }
        if (candidates.length === 0) {
            return false;
        }
        let target = null;
        if (key === Qt.Key_Left || key === Qt.Key_Right) {
            let best = Infinity;
            for (let candidate of candidates) {
                let cy = candidate.rect.y + candidate.rect.height / 2;
                if (fy < candidate.rect.y || fy > candidate.rect.y + candidate.rect.height) {
                    continue;
                }
                let cx = candidate.rect.x + candidate.rect.width / 2;
                if (key === Qt.Key_Left ? cx >= fx : cx <= fx) {
                    continue;
                }
                let distance = Math.abs(cx - fx);
                if (distance < best) {
                    best = distance;
                    target = candidate.item;
                }
            }
        } else {
            let inDirection = [];
            let nearest = Infinity;
            for (let candidate of candidates) {
                let cy = candidate.rect.y + candidate.rect.height / 2;
                let distance;
                if (key === Qt.Key_Down) {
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
                inDirection.push({
                    item: candidate.item,
                    x: candidate.rect.x + candidate.rect.width / 2,
                    distance: distance
                });
                nearest = Math.min(nearest, distance);
            }
            let best = Infinity;
            for (let candidate of inDirection) {
                if (candidate.distance > nearest + from.height / 2) {
                    continue;
                }
                let distance = Math.abs(candidate.x - fx);
                if (distance < best) {
                    best = distance;
                    target = candidate.item;
                }
            }
        }
        if (!target) {
            return false;
        }
        target.forceActiveFocus(Qt.ShortcutFocusReason);
        if (typeof target.action === "function") {
            target.action();
            if (settingsKeyboard.labelsShown) {
                Qt.callLater(() => {
                    if (settingsKeyboard.active) {
                        settingsKeyboard.refresh();
                    }
                });
            }
        }
        return true;
    }

    // Scrolls every Flickable/ListView the item is inside so it is visible.
    // Same approach as MenuNavigation.scrollIntoView.
    function scrollIntoView(item) {
        if (!item) {
            return;
        }
        let ancestor = item.parent;
        while (ancestor) {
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
}
