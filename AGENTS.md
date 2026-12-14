## Purpose
This project provides a UI for a user of a hyprland Linux environment.
This document is intended to orient automated/agentic contributors to build this project.

## Environment
- Quickshell config (used with latest release of quickshell): manages the UI
  - Check the installed version (`qs --version`) and use the matching docs, e.g. https://quickshell.org/docs/v0.3.2/types/ - APIs change between releases.
  - The config hot-reloads when files are saved, so the human sees changes immediately.
- Backend: `qs-conf-daemon` (a separate Rust project, `~/projects/personal/qs-conf-daemon`, running as a systemd user service) provides the system data and actions. Its README lists the topics, methods and payloads.
- Primary languages/artifacts: QML (`*.qml`).

## General code guidance

1. Codestyle
Use your best judgement and keep in mind that:
  - qmlls will be used for formatting by the human after you work on any QML code
  - you must not run it unless the user explicitly requests it

2. Project structure
  - Store icons/assets under `default/assets/` and reference via `Qt.resolvedUrl` or relative paths.
  - Daemon: system data and actions come from `qs-conf-daemon`. QML talks to it through two building blocks:
    - `Daemon` (singleton): the socket connection. `Daemon.call(method, params, callback)` calls a method (`callback(result, error)`; without a callback it's fire-and-forget), `Daemon.connected` says whether the daemon is reachable (`connectionState` has the details). It reconnects and re-subscribes by itself. `DaemonIndicator` (rightmost on the bottom bar) shows the connection state; from a terminal, `qs ipc call daemon status` and `qs ipc call daemon ping` (result in `qs log`) check it.
    - `DaemonTopic { topic: "cpu.details"; active: menuVisible; onData: payload => … }`: a subscription held while `active` (the daemon only samples subscribed topics); `latest` holds the last payload. Bar widgets bind to it as `readonly property var x: Daemon.connected ? someTopic.latest : null` and show "…" while that is null, so stale values aren't shown while the daemon is down.
    - New system data or actions are added to qs-conf-daemon (a topic or method, see its `AGENTS.md`), with a `DaemonTopic`/`Daemon.call` consumer here. Don't add polling `Process`es, scripts or shell pipelines to QML for them. A few commands are still run from QML and stay: `nmcli` (Wi-Fi rescan), `hyprctl eval` (`AutoRotate.qml`), `systemctl reboot/poweroff` and the program picker's launches.

3. Safety
  - Do not `git commit` anything ever. In this repo, that is the human's job.
  - Only run any scripts or Bash commands if a user explicitly requested or approved them.

## Guidance for UI code

1. Build / Run / Install / Test / Lint / Type-check / Formatting - NO STEPS
There are no steps of the above type that you would need to take after changing the UI code (qml/js) - since this is a Quickshell config, the only way to check anything is for a human to actually press the buttons.
Also, do not use any tools for previewing or testing QML - the human operator will do that themself.

Debugging: when behaviour can't be worked out from the code, add temporary `console.log` calls (with a common, greppable prefix), ask the human to reproduce the issue, then read the output with `qs log` (e.g. `qs log --no-color -t 300`; `qs log --help` for more). Remove the logging once the issue is understood. Reading Qt/Quickshell/Hyprland sources (matching the installed versions) has also been effective for input/focus issues.

2. File organization
  - Keep QML components in logically-named files (current pattern: `default/*.qml`).
  - Name QML types in PascalCase.

3. Codestyle
  - Prefer reusable components and small property sets per component.
  - Heavy logic belongs in the daemon, not in QML handlers.

4. Layout and sizing
  - Components report their natural size via `implicitWidth`/`implicitHeight`; layouts pick that up automatically. Do not add `preferredWidth`-style properties or compute sizes from `childrenRect`.
  - Bar widgets set `Layout.fillHeight: true` themselves, so `shell.qml` stays a plain list of widgets inside two `Bar`s. Exactly one item per bar should have `Layout.fillWidth: true` to take up the remaining space.
  - Widgets with changing text (percentages etc.) reserve room for their widest value (`BarButton.toggleTextWidest`) so they don't resize on every update.
  - Use `Separator` between bar widgets and between menu rows instead of borders.
  - Shared sizes and colours live in `AppConstants` (e.g. `barHeight`, `loadBarAlpha`); don't hard-code them.

5. Shared building blocks
  - `Bar`: a top or bottom panel; children are laid out left to right. Its background is a shader (`assets/shaders/BarBackground.frag`) whose compiled `.qsb` is committed next to it; after editing the `.frag`, rebuild it with the `qsb` command at the top of the file. The blur behind it comes from Hyprland's `quickshell-bar` layer rule (in `~/.config/hypr/hyprland.lua`), whose `ignore_alpha` must match `AppConstants.barBlurAlphaThreshold`.
  - `BarButton`: clickable bar widget with an optional icon and text, sized to fit them.
  - `DropdownMenu`: a `BarButton` that opens a `PopupWindow` anchored to it (`opensUpward: true` on the bottom bar). Menu rows go in `menuContent` (their root is `navRoot`, for keyboard navigation). With `toggleOnClick: false` the widget opens the menu itself (the window pills in `WindowControls` do so on right click or, via `BarButton.handlesPressAndHold`, on press and hold); `showsHint: false` keeps it out of `DropdownHints`, and `showsDigitHint: true` gives it a digit label instead (the window pills).
  - Menu rows: `DropdownMenuItem` (base row with hover, click `action` and separator), `IconMenuItem` (centred icons and/or label), `UsageMenuItem` (label, value and a usage bar, plus an optional smaller second line via `detailLabel`/`detailValueText`), `TabMenuItem` (one tab of a row of them, underlined while selected; the label is optional), `ToggleMenuItem` (a switch and a label, faded while not `available`), `SliderMenuItem` (a `[-] bar [+]` level row reporting changes through `moved`), `DropdownMenuHeader` (section header). A row (or `WindowActionButton`) is reachable with the keyboard while `navigable` (it has an `action` and is enabled); `action: null` rows are display-only and skipped. Every item with an action gets a key (mnemonic via `navKey`, unique per menu and never `h j k l`, which move the focus; otherwise an auto-assigned letter), assigned from all of them so enabling/disabling or new rows don't move existing letters. The letters always work; `Tab` only shows or hides them, and a disabled item's letter does nothing until it's enabled. `NavFocusFrame` draws the focus ring and the key label; `DropdownMenuItem` and `WindowActionButton` each hold one.
  - Lights: `Lights` (singleton; the daemon's `lights` topic and the `lights.*` calls, throttled while dragging; anything that reads or changes the lights, e.g. future automation, goes through it), `LightsMenu` (bottom bar, hidden without lights; power, brightness and `pages`, so far only "Zones"), `LightsTargetMenuItem` (a row for all zones / a device / a zone), `LightsSettingEditor` (edits one `{effect, colors, speed}` setting and only reports it through `edited`, so it can also edit e.g. an automation rule's setting).
  - `AppIcon`: an application's icon (a desktop entry's `icon`), falling back to a Font Awesome icon when it has none or the theme lacks it.
  - `ScrollingMenuList`: shows at most `maxVisibleRows` of the rows inside it and scrolls the rest (Wi-Fi networks, Bluetooth devices).
  - `BarScrollArea`: a horizontally draggable strip for bar widgets with more items than fit (`WorkspaceControl`, `WindowControls`), with `reveal(left, right)` and `scrollByItems(lefts, steps)`. A side with more content hides it under a `BarScrollEdge` (a chevron, or the key that scrolls that way while the bar hints are shown, `Dropdowns.barHintsShown`) and fades it in next to it; revealing and keyboard scrolling keep items clear of both (`edgeInset`). `WorkspaceControl` is at most ten pills wide (fewer pills: just their width), and no wider than the space up to the right-hand widgets minus the window list's `Layout.minimumWidth` (room for 1.5 of its widest pill), see its `Layout.maximumWidth` in `shell.qml`; its "+" stays outside the strip, the focused workspace is kept in view and the wheel still switches workspaces.
  - `DropdownHints`: keyboard access to dropdowns via `qs ipc call dropdownHints toggle`. It grabs the keyboard with a tiny click-through overlay window. It has two modes: `hints` (each `DropdownMenu` shows its key label while `Dropdowns.hintedMenus` or `Dropdowns.digitHintedMenus` contains it; `,`/`.` scroll the window list and `<`/`>` the workspaces, by their `keyboardScrollStep`) and `menu` (the open menu is navigated by `MenuNavigation`: arrows/`hjkl` move, `Enter`/`Space` activate, item letters always activate, `Tab` toggles the letters, `Escape` closes). `toggle` shows the bar hints, navigates a menu opened with the mouse, or goes back to the hints.
  - Singletons: `AppConstants` (theme), `Dropdowns` (only one dropdown/launcher open at a time, plus the list of all dropdown menus, the ones currently showing key labels, and the keyboard navigation state), `MenuNavigation` (spatial keyboard navigation inside the open menu), `WindowActions` (Hyprland window move/float/close/focus), `Screenshots` (captures of a window, screen or region through the daemon's `screenshot.capture`), `ThemeMode` (mirrors the daemon's `theme` topic), `Lights` (see above), `CustomActions` (the user's custom actions, kept in the gitignored `actions.json` at the repo root and edited from `CustomActionsMenu`), `NotificationCenter` (the notification server: which notifications exist, which are shown as toasts, and requests to open/focus the notification area; `qs ipc call notifications activate` runs the newest toast's or the focused notification's default action).
  - On-screen keyboard: `OnScreenKeyboard` (the bar button and the keyboard's window, with its menu button; also auto-show, driven by the daemon's `osk.input` and `osk.keyboards`: `osk.input` holds the seat's input method while subscribed, so it's only subscribed while auto-show could fire, and only a keyboard auto-show opened is hidden by it; showing or hiding it by hand wins, see `setShown`), `KeyGrid` (one half of the keys), `OskMenu` (its menu, drawn inside the keyboard's window), `OskEditOverlay` (a screen-sized window over the keyboard while it's moved or resized, so that drags aren't measured in a window that moves under them), `OskButton` (touch-sized button of these). Singletons: `OskConfig` (hand-edited options in the gitignored `osk.json` at the repo root: where the menu button sits, and when the keyboard shows itself for a focused text field: never, always or without a physical keyboard, minus purposes, window classes and newly opened windows), `OskState` (what the menu changes: floating/pinned, position, scale, sound volume; kept in Quickshell's state dir), `OskSounds` (key sounds, played by the daemon's `sound.play` through one PipeWire stream; not in QML, because Qt Multimedia's `SoundEffect` crashed and can freeze the shell).
  - Notifications: `NotificationCard` (one notification, full or `compact`), `NotificationList` (the notification area at the top of `DateClock`'s menu), `NotificationToasts` (bottom-right toasts, one window per screen in `shell.qml`).
  - `ProgramPicker`, `WifiPasswordPrompt`, `NotificationReplyPrompt`, `CustomActionEditor` and `SessionActionDialog` use their own keyboard-focusable `PanelWindow` instead of a popup, because popups can't reliably get keyboard focus. Every window with `WlrKeyboardFocus.Exclusive` (these and `DropdownHints`) holds a `ShellPrompt { window: … }`, which reports it to the `ShellPrompts` singleton while visible. The OSK's auto-show relies on it: for a field in a layer surface, the daemon's `osk.input` names whatever Hyprland window had focus before, so while a prompt is open its window checks are skipped (`oskAutoShow: false` on the program picker, which is made for touch, keeps the keyboard away instead). Add one to any new keyboard-focused window.

6. Known pitfalls
  - Hover inside dropdown menus: a `MouseArea` with `hoverEnabled: true` (or a hover-enabled Control such as a `ScrollBar`) accepts hover events, and Qt then stops delivering hover to its ancestors. This breaks the menu-level `HoverHandler` that closes menus when the mouse leaves. Inside menus, track hover with `HoverHandler` and use `MouseArea` only for clicks.
  - Touch produces hover too: Qt Quick (6.12, `QQuickDeliveryAgent`) treats the first touch point as the mouse position and delivers synthetic hover events from the core pointer device (on this machine Qt Wayland's gesture device, named "touchpad", type `TouchPad`), so `HoverHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad }` does not filter touch out, and a real touchpad can't be told apart from touch by device. To detect touch, use `HoverHandler { acceptedDevices: PointerDevice.TouchScreen }`: it is `hovered` while a finger is down, even if a child `MouseArea` grabbed the touch. `PointHandler`/`TapHandler` on an ancestor never see such touches, because single-point handlers skip points that are already exclusively grabbed (see `DropdownMenu.touchUsed`).
  - Reading logs from a sandboxed shell: `qs` needs `WAYLAND_DISPLAY` (e.g. `WAYLAND_DISPLAY=wayland-1 qs log -i <id>`, find the id with `qs list --all`), otherwise it may read a stale instance's log. Qt's internal input logging only appears if the shell was started with e.g. `QT_LOGGING_RULES='qt.quick.pointer*.debug=true;qt.quick.touch*.debug=true;qt.quick.handler*.debug=true'`.
  - Do not use `HyprlandFocusGrab` for the dropdown popups: with a grab active the popup got no pointer input at all (no hover; clicks inside counted as outside), even when the grab was started only after the popup's window was shown. As a result, dropdowns don't close on clicks outside of them.
  - Keyboard-focusable `PanelWindow`s use `WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive`, not `focusable: true` (on-demand). Since Hyprland 0.57, mapping a layer surface runs a simulated mouse move, and with `follow_mouse = 1` the window under the cursor immediately takes back keyboard focus from an on-demand layer.
  - Layouts and positioners place their children only when they're polished (before the next frame), so children's `x` can be stale right after a change. Call `ensurePolished()` on the layout before reading positions; `Layout`'s `forceLayout()` doesn't exist in this Qt version.
  - Inline components (`component Foo: Item {}`) failed to load here ("Foo is not a type"); put such types in their own file. A newly added file may only be picked up by the next reload.
  - Repeaters whose model is a JS array recreate every delegate whenever the array is reassigned. For data that updates periodically, use a fixed-count model (e.g. `model: 5`) with delegates that read `someArray[index]`, or only reassign the array when the data actually changed. Otherwise rows flicker and lose hover.

