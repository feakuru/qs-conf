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

            Bar {
                screen: screenScope.modelData

                WorkspaceControl {
                    id: workspaceControl
                    Layout.leftMargin: 5
                    // No wider than the space up to the right-hand widgets,
                    // minus the room the window list keeps for itself (it
                    // takes what is left).
                    Layout.maximumWidth: Math.max(0, systemTrayPanel.x - x - windowControls.Layout.minimumWidth - (windowsSeparator.visible ? windowsSeparator.width + windowsSeparator.Layout.leftMargin + windowsSeparator.Layout.rightMargin : 0))
                }

                Separator {
                    id: windowsSeparator
                    visible: windowControls.hasWindows
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                }

                // Takes up all the space between the workspaces and the
                // right-hand widgets.
                WindowControls {
                    id: windowControls
                }

                SystemTrayPanel {
                    id: systemTrayPanel
                }

                Separator {
                    visible: systemTrayPanel.hasItems
                }

                VpnIndicator {}

                Separator {}

                NetworkIndicator {}

                Separator {}

                BluetoothIndicator {}

                Separator {}

                SoundIndicator {}

                Separator {}

                ScreenshotMenu {}

                Separator {}

                OnScreenKeyboard {
                    layoutName: kbLayoutIndicator.currentLayoutName
                }

                Separator {}

                KbLayoutIndicator {
                    id: kbLayoutIndicator
                }

                Separator {}

                PowerIndicator {}
            }

            DropdownPopup {}

            Bar {
                screen: screenScope.modelData
                atBottom: true

                ProgramPicker {}

                Separator {}

                // Only on machines with lights.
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

                CustomActionsMenu {}

                Separator {}

                CpuIndicator {}

                Separator {}

                RamIndicator {}

                Separator {}

                GpuIndicator {}

                Separator {}

                DiskIndicator {}

                Separator {}

                DateClock {}

                Separator {}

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
