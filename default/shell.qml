//@ pragma UseQApplication
import Quickshell
import QtQuick
import QtQuick.Layouts

Scope {
    // Panels are recreated whenever the primary screen changes: when an output
    // is unplugged the compositor closes its layer surfaces, and Quickshell
    // does not reopen a closed window just because its `screen` changes.
    Variants {
        model: AppConstants.primaryScreen ? [AppConstants.primaryScreen] : []

        Scope {
            id: screenScope
            required property var modelData

            // Bar widget visibility (ShellSettings, BarSettingsPage).
            readonly property bool showWorkspaces: ShellSettings.widgetVisible("workspaces")
            readonly property bool showWindows: ShellSettings.widgetVisible("windows")
            readonly property bool showTray: ShellSettings.widgetVisible("tray")
            readonly property bool showVpn: ShellSettings.widgetVisible("vpn")
            readonly property bool showNetwork: ShellSettings.widgetVisible("network")
            readonly property bool showBluetooth: ShellSettings.widgetVisible("bluetooth")
            readonly property bool showSound: ShellSettings.widgetVisible("sound")
            readonly property bool showScreenshots: ShellSettings.widgetVisible("screenshots")
            readonly property bool showKeyboard: ShellSettings.widgetVisible("keyboard")
            readonly property bool showKeyboardLayout: ShellSettings.widgetVisible("keyboardLayout")
            readonly property bool showPower: ShellSettings.widgetVisible("power")
            readonly property bool showPrograms: ShellSettings.widgetVisible("programs")
            readonly property bool showActions: ShellSettings.widgetVisible("actions")
            readonly property bool showCpu: ShellSettings.widgetVisible("cpu")
            readonly property bool showRam: ShellSettings.widgetVisible("ram")
            readonly property bool showGpu: ShellSettings.widgetVisible("gpu")
            readonly property bool showDisk: ShellSettings.widgetVisible("disk")
            readonly property bool showDateClock: ShellSettings.widgetVisible("dateClock")

            // Whether a visible top-bar widget follows the one being
            // separated, so hidden widgets don't leave separators behind (or
            // two separators next to each other).
            readonly property bool anyAfterVpn: showNetwork || showBluetooth || showSound || showScreenshots || showKeyboard || showKeyboardLayout || showPower
            readonly property bool anyAfterNetwork: showBluetooth || showSound || showScreenshots || showKeyboard || showKeyboardLayout || showPower
            readonly property bool anyAfterBluetooth: showSound || showScreenshots || showKeyboard || showKeyboardLayout || showPower
            readonly property bool anyAfterSound: showScreenshots || showKeyboard || showKeyboardLayout || showPower
            readonly property bool anyAfterScreenshots: showKeyboard || showKeyboardLayout || showPower
            readonly property bool anyAfterKeyboard: showKeyboardLayout || showPower

            Bar {
                screen: screenScope.modelData

                WorkspaceControl {
                    id: workspaceControl
                    visible: screenScope.showWorkspaces
                    Layout.leftMargin: 5
                    // No wider than the space up to the right-hand widgets,
                    // minus the room the window list keeps for itself (it
                    // takes what is left).
                    Layout.maximumWidth: Math.max(0, rightWidgetsStart.x - x - (screenScope.showWindows ? windowControls.Layout.minimumWidth : 0) - (windowsSeparator.visible ? windowsSeparator.width + windowsSeparator.Layout.leftMargin + windowsSeparator.Layout.rightMargin : 0))
                }

                Separator {
                    id: windowsSeparator
                    visible: screenScope.showWorkspaces && screenScope.showWindows && windowControls.hasWindows
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                }

                // Takes up all the space between the workspaces and the
                // right-hand widgets.
                WindowControls {
                    id: windowControls
                    visible: screenScope.showWindows
                }

                // Keeps the right-hand widgets on the right while the window
                // list is hidden.
                Item {
                    visible: !screenScope.showWindows
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }

                // Marks where the right-hand widgets start, for the
                // workspace strip's Layout.maximumWidth.
                Item {
                    id: rightWidgetsStart
                    Layout.preferredWidth: 0
                    Layout.preferredHeight: 0
                }

                SystemTrayPanel {
                    id: systemTrayPanel
                    visible: screenScope.showTray
                }

                Separator {
                    visible: screenScope.showTray && systemTrayPanel.hasItems && (screenScope.showVpn || screenScope.anyAfterVpn)
                }

                VpnIndicator {
                    visible: screenScope.showVpn
                }

                Separator {
                    visible: screenScope.showVpn && screenScope.anyAfterVpn
                }

                NetworkIndicator {
                    visible: screenScope.showNetwork
                }

                Separator {
                    visible: screenScope.showNetwork && screenScope.anyAfterNetwork
                }

                BluetoothIndicator {
                    visible: screenScope.showBluetooth
                }

                Separator {
                    visible: screenScope.showBluetooth && screenScope.anyAfterBluetooth
                }

                SoundIndicator {
                    visible: screenScope.showSound
                }

                Separator {
                    visible: screenScope.showSound && screenScope.anyAfterSound
                }

                ScreenshotMenu {
                    visible: screenScope.showScreenshots
                }

                Separator {
                    visible: screenScope.showScreenshots && screenScope.anyAfterScreenshots
                }

                OnScreenKeyboard {
                    visible: screenScope.showKeyboard
                    layoutName: kbLayoutIndicator.currentLayoutName
                }

                Separator {
                    visible: screenScope.showKeyboard && screenScope.anyAfterKeyboard
                }

                KbLayoutIndicator {
                    id: kbLayoutIndicator
                    visible: screenScope.showKeyboardLayout
                }

                Separator {
                    visible: screenScope.showKeyboardLayout && screenScope.showPower
                }

                PowerIndicator {
                    visible: screenScope.showPower
                }
            }

            DropdownPopup {}

            Bar {
                screen: screenScope.modelData
                atBottom: true

                ProgramPicker {
                    visible: screenScope.showPrograms
                }

                Separator {
                    visible: screenScope.showPrograms
                }

                // Only on machines with lights (see LightsMenu.qml).
                LightsMenu {
                    id: lightsMenu
                }

                Separator {
                    visible: lightsMenu.visible
                }

                Item {
                    Layout.fillWidth: true
                }

                Separator {}

                CustomActionsMenu {
                    visible: screenScope.showActions
                }

                Separator {
                    visible: screenScope.showActions
                }

                CpuIndicator {
                    visible: screenScope.showCpu
                }

                Separator {
                    visible: screenScope.showCpu
                }

                RamIndicator {
                    visible: screenScope.showRam
                }

                Separator {
                    visible: screenScope.showRam
                }

                GpuIndicator {
                    visible: screenScope.showGpu
                }

                Separator {
                    visible: screenScope.showGpu
                }

                DiskIndicator {
                    visible: screenScope.showDisk
                }

                Separator {
                    visible: screenScope.showDisk
                }

                DateClock {
                    visible: screenScope.showDateClock
                }

                Separator {
                    visible: screenScope.showDateClock
                }

                ShellControlsMenu {}
            }

            NotificationToasts {
                screen: screenScope.modelData
            }

            DropdownHints {
                screen: screenScope.modelData
                workspaceList: workspaceControl
                windowList: windowControls
            }
        }
    }
}
