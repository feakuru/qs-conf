import QtQuick
import QtQuick.Layouts
import Quickshell

DropdownMenu {
    id: screenshotMenu

    toggleIconSource: Qt.resolvedUrl("assets/icons/fontawesome/solid/camera.svg")

    menuWidth: 220
    menuComponent: Component {
        ColumnLayout {
            spacing: 0

            DropdownMenuHeader {
                text: "screenshot"
            }
            IconMenuItem {
                iconNames: ["desktop"]
                text: "Whole screen"
                textPixelSize: 17
                navKey: "s"
                action: () => {
                    screenshotMenu.closeMenu();
                    Screenshots.captureScreen(AppConstants.primaryScreen);
                }
            }
            IconMenuItem {
                iconNames: ["crop-simple"]
                text: "Region"
                textPixelSize: 17
                navKey: "r"
                action: () => {
                    screenshotMenu.closeMenu();
                    Screenshots.captureRegion();
                }
            }
        }
    }
}
