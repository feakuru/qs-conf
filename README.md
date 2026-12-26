# My Quickshell config

This is my personal config for Quickshell. It includes a top bar and a bottom bar and multiple widgets. I should write/record a proper explanation here when I develop a fully functional version.

## Dependencies

This list might not be exhaustive. I am running this over Arch with Gnome installed, so a lot of deps are already available by default.

- [`qs-conf-daemon`](https://github.com/feakuru/qs-conf-daemon), installed and enabled as a systemd user service (see its README). It provides the system data (CPU, RAM, GPU, disk, network, VPN, keyboard state, brightness, Bluetooth rfkill) and the actions (theme, lock, screenshots, on-screen keyboard and its key sounds, running custom actions and their file chooser, network speed limits); its README also lists what it needs at runtime
- `ydotoold` running, for the on-screen keyboard (started by the Hyprland config)
- `nmcli`
- `nethogs`, for per-process network usage in the network dropdown (see below)
- `pactl`
- `hyprshot`
- a file manager implementing `org.freedesktop.FileManager1` (e.g. Nautilus), to show a screenshot in its folder (otherwise the folder is opened with `xdg-open`)
- `xdg-terminal-exec` (available on Arch only as a separate AUR at the time of writing)

### nethogs setup

The network dropdown lists the processes using the most bandwidth, measured by `nethogs` (run by `qs-conf-daemon`, only while the dropdown is open). `nethogs` captures packets, so to run it without root it needs these capabilities on its binary:

```sh
sudo pacman -S nethogs
sudo setcap "cap_net_admin,cap_net_raw,cap_dac_read_search,cap_sys_ptrace+pe" "$(command -v nethogs)"
```

Check with `getcap "$(command -v nethogs)"`. Package upgrades replace the binary and drop the capabilities, so re-run `setcap` after `nethogs` updates (or add a pacman hook for it). Without them, the dropdown shows the error instead of the process list.

### Network speed limits

The network dropdown's "Speed limits" section limits an interface's download and upload speed (each on or off, with a rate from 64 KiB/s to 100 MiB/s). It lists the bar's device first, then other interfaces with limits and remembered ones; click one to edit it, or its × to remove its limits. "Remember" sets the limits again at login and when the interface comes back (e.g. a USB adapter). The earth icon on the bar is tinted while the bar's device is limited. A limit on a physical interface also limits VPN traffic through it.

Changing limits needs `qs-conf-daemon`'s `qs-conf-daemon-netlimit` helper, installed with its capability and for a group you're in (see the daemon's README, "Installation"). Without it, the section shows why and lists the limits read-only. A direction already shaped by another program's qdisc is left alone.

The GPU dropdown's process list needs no setup: it reads DRM fdinfo from `/proc` (AMD, Intel and other DRM drivers; only your own processes are visible) or uses NVML (the NVIDIA driver's `libnvidia-ml`) on NVIDIA.

## Settings

Settings are opened from the bottom bar's sliders button. Changes apply right away. Everything is kept in `.settings/` at the root of this repository (gitignored, with a tracked `.gitkeep` so the folder exists on a fresh checkout), one JSON file per section and easy to copy to another machine:

- `font.json` — font family, weight and scale;
- `colors.json` — the shell's colour overrides, per dark/light theme;
- `theme.json` — the theme mode (`dark` or `light`) applied when the shell starts;
- `bar.json` — bar height and which bar widgets are hidden (`widgets`, an object of widget id to `false`);
- `notifications.json` — do not disturb, max toasts and the default toast timeout (ms; 0 means until dismissed);
- `osk.json` — on-screen keyboard options (menu button position, auto-show);
- `osk-state.json` — on-screen keyboard placement, size and key sound volume;
- `actions.json` — custom actions.

Missing files use the defaults, and changes made to them by hand apply right away.

## On-screen keyboard

The keyboard is toggled from its bar button or with `qs ipc call osk toggle`. The small `…` button on the keyboard (top-left by default) opens its menu, which has:
- Float / Top / Bottom: float it anywhere, or pin it to the top or bottom of the screen (pinned, windows make room for it);
- Move / resize: drag it around, or drag the handle to resize it;
- Hide;
- the key sound volume and mute;
- a note when auto-show (below) is unavailable.

These choices are saved in `.settings/osk-state.json`. Options go in `.settings/osk.json` (created with the defaults on first start, reloaded on save; the Keyboard settings page edits them too):

```json
{
    "menuButton": {
        "position": "top-left"
    },
    "autoShow": {
        "when": "no-keyboard",
        "skipPurposes": [],
        "skipWindowClasses": [],
        "newWindowDelayMs": 500
    }
}
```

- `menuButton.position` is one of `top-left`, `top-center`, `top-right`, `bottom-left`, `bottom-center`, `bottom-right`.
- `autoShow.when`: when the keyboard shows itself while a text field has focus: `off`, `no-keyboard` (only while no physical keyboard is attached, e.g. a tablet with its keyboard cover detached) or `always`. It hides again once no field has focus, but only if it showed itself: a keyboard opened by hand stays open. Hidden by hand while a field has focus, it stays hidden until no field has focus any more (moving straight to another field doesn't count).
- `autoShow.skipPurposes`: text fields of these purposes never show it, e.g. `["terminal"]` (a focused terminal counts as a text field for as long as it has focus). Any of `normal`, `alpha`, `digits`, `number`, `phone`, `url`, `email`, `name`, `password`, `pin`, `date`, `time`, `datetime`, `terminal`.
- `autoShow.skipWindowClasses`: nor do text fields in windows of these classes (as `hyprctl clients` shows them, compared without case), e.g. `["org.telegram.desktop", "slack"]`.
- `autoShow.newWindowDelayMs`: nor do text fields that get focus within this many milliseconds of their window opening (`0` turns this off). Chat apps focus their message box as soon as they open (Telegram after about 0.5 s, Slack after about 3 s); longer delays than the default get in the way of fields focused on purpose soon after opening, so leave slow apps out by class instead.

The window checks don't apply to the shell's own prompts (the action editor, the Wi-Fi password and notification reply prompts, …): their fields always show the keyboard, except the program picker's search field, which never does, since the picker is made to be used by touch.

Auto-show learns about focused text fields through the daemon's `osk.input`, which makes the daemon the seat's input method while auto-show could fire. Known limits:
- There is one input method per seat: while fcitx5, ibus or similar runs, auto-show is unavailable (the keyboard's menu says so).
- Chromium and Electron apps only report text fields with `--enable-wayland-ime` (newer Chromium may also want `--wayland-text-input-version=3`); XWayland apps never do.
- Tapping a field that already has focus doesn't trigger it again: if the keyboard is hidden by hand while a field has focus, it stays hidden until focus moves away and back.
