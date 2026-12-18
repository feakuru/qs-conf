import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// SettingsWindow's "Keyboard" category: the on-screen keyboard's placement,
// size and key sound (OskState), and its options (OskConfig): menu button
// position and auto-show.
ColumnLayout {
    id: keyboardSettingsPage

    readonly property var whenOptions: [
        {
            value: "off",
            label: "Off",
            iconName: "eye-slash"
        },
        {
            value: "no-keyboard",
            label: "No keyboard",
            iconName: "keyboard"
        },
        {
            value: "always",
            label: "Always",
            iconName: "eye"
        }
    ]
    readonly property var positionLabels: ({
            "top-left": "Top left",
            "top-center": "Top center",
            "top-right": "Top right",
            "bottom-left": "Bottom left",
            "bottom-center": "Bottom center",
            "bottom-right": "Bottom right"
        })
    readonly property var purposeLabels: ({
            normal: "Normal text",
            alpha: "Alphabetic",
            digits: "Digits",
            number: "Number",
            phone: "Phone number",
            url: "URL",
            email: "Email",
            name: "Name",
            password: "Password",
            pin: "PIN",
            date: "Date",
            time: "Time",
            datetime: "Date and time",
            terminal: "Terminal"
        })

    function positionLabel(position: string): string {
        return keyboardSettingsPage.positionLabels[position] ?? position;
    }

    function purposeLabel(purpose: string): string {
        return keyboardSettingsPage.purposeLabels[purpose] ?? purpose;
    }

    function addWindowClass(): void {
        let value = classField.text.trim();
        if (value === "") {
            return;
        }
        OskConfig.addAutoShowSkipWindowClass(value);
        classField.text = "";
        if (SettingsKeyboard.labelsShown) {
            Qt.callLater(() => {
                if (SettingsKeyboard.active) {
                    SettingsKeyboard.refresh();
                }
            });
        }
    }

    spacing: 0

    Flickable {
        id: keyboardSettingsFlickable
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: keyboardSettingsColumn.implicitHeight

        ScrollBar.vertical: ScrollBar {
            id: keyboardSettingsScrollBar
            width: AppConstants.settingsScrollBarWidth
            policy: keyboardSettingsFlickable.contentHeight > keyboardSettingsFlickable.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
        }

        ColumnLayout {
            id: keyboardSettingsColumn
            width: keyboardSettingsFlickable.width - (keyboardSettingsScrollBar.policy === ScrollBar.AlwaysOn ? keyboardSettingsScrollBar.width : 0)
            spacing: 0

            DropdownMenuHeader {
                text: "Keyboard"
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 0

                TabMenuItem {
                    implicitHeight: 52
                    iconName: "up-down-left-right"
                    text: "Float"
                    selected: OskState.mode === "floating"
                    action: () => OskState.setMode("floating")
                }

                TabMenuItem {
                    implicitHeight: 52
                    iconName: "arrows-up-to-line"
                    text: "Top"
                    selected: OskState.mode === "top"
                    action: () => OskState.setMode("top")
                }

                TabMenuItem {
                    implicitHeight: 52
                    iconName: "arrows-down-to-line"
                    text: "Bottom"
                    selected: OskState.mode === "bottom"
                    action: () => OskState.setMode("bottom")
                }
            }

            SliderMenuItem {
                implicitHeight: 52
                from: Math.round(OskState.minScale * 100)
                to: Math.round(OskState.maxScale * 100)
                step: 5
                value: Math.round(OskState.scale * 100)
                iconName: "font"
                text: `Key size ${shownValue}%`
                onMoved: value => OskState.setScale(value / 100)
            }

            DropdownMenuHeader {
                text: "Key sounds"
            }

            ToggleMenuItem {
                text: "Mute key sounds"
                checked: OskState.muted
                toggle: () => OskState.setMuted(!OskState.muted)
            }

            SliderMenuItem {
                implicitHeight: 52
                from: 0
                to: 100
                step: 5
                value: Math.round(OskState.volume * 100)
                iconName: "volume-high"
                text: `Key sound volume ${shownValue}%`
                onMoved: value => OskState.setVolume(value / 100)
            }

            DropdownMenuHeader {
                text: "Menu button"
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 3
                columnSpacing: 0
                rowSpacing: 0

                Repeater {
                    model: OskConfig.menuButtonPositions
                    delegate: TabMenuItem {
                        required property string modelData

                        implicitHeight: 46
                        iconName: modelData.startsWith("top") ? "arrow-up" : "arrow-down"
                        text: keyboardSettingsPage.positionLabel(modelData)
                        selected: OskConfig.menuButtonPosition === modelData
                        action: () => OskConfig.setMenuButtonPosition(modelData)
                    }
                }
            }

            DropdownMenuHeader {
                text: "Auto-show"
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 0

                Repeater {
                    model: keyboardSettingsPage.whenOptions
                    delegate: TabMenuItem {
                        required property var modelData

                        implicitHeight: 52
                        iconName: modelData.iconName
                        text: modelData.label
                        selected: OskConfig.autoShowWhen === modelData.value
                        action: () => OskConfig.setAutoShowWhen(modelData.value)
                    }
                }
            }

            DropdownMenuItem {
                implicitHeight: 56
                showSeparator: false

                StyledText {
                    anchors.centerIn: undefined
                    anchors.fill: parent
                    anchors.margins: 12
                    horizontalAlignment: Text.AlignLeft
                    wrapMode: Text.WordWrap
                    font.pixelSize: AppConstants.fontSize(13)
                    color: AppConstants.mutedIconColor
                    text: "Shows the keyboard while a text field has focus (and hides it again once none has, if it showed itself)."
                }
            }

            SliderMenuItem {
                implicitHeight: 52
                from: 0
                to: 2000
                step: 100
                value: Math.round(OskConfig.autoShowNewWindowDelayMs)
                iconName: "clock"
                text: shownValue === 0 ? "New window delay: off" : `New window delay ${shownValue} ms`
                onMoved: value => OskConfig.setAutoShowNewWindowDelayMs(value)
            }

            DropdownMenuHeader {
                text: "Never show for"
            }

            Repeater {
                model: OskConfig.autoShowPurposes
                delegate: ToggleMenuItem {
                    required property string modelData

                    text: keyboardSettingsPage.purposeLabel(modelData)
                    checked: OskConfig.autoShowSkipPurposes.includes(modelData)
                    toggle: () => OskConfig.setAutoShowSkipPurpose(modelData, !OskConfig.autoShowSkipPurposes.includes(modelData))
                }
            }

            DropdownMenuHeader {
                text: "Never show in windows"
            }

            DropdownMenuItem {
                implicitHeight: 52
                showSeparator: false

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 6

                    TextField {
                        id: classField
                        Layout.fillWidth: true
                        implicitHeight: 40
                        font.pixelSize: AppConstants.fontSize(16)
                        font.family: AppConstants.defaultFont
                        font.weight: AppConstants.fontWeight
                        placeholderText: "Window class, e.g. org.telegram.desktop"
                        activeFocusOnTab: true
                        Keys.onReturnPressed: keyboardSettingsPage.addWindowClass()
                        Keys.onEnterPressed: keyboardSettingsPage.addWindowClass()
                    }

                    WindowActionButton {
                        iconName: "plus"
                        enabledAction: classField.text.trim().length > 0
                        action: () => keyboardSettingsPage.addWindowClass()
                    }
                }
            }

            DropdownMenuItem {
                visible: OskConfig.autoShowSkipWindowClasses.length === 0
                implicitHeight: 44
                showSeparator: false

                StyledText {
                    font.pixelSize: AppConstants.fontSize(13)
                    color: AppConstants.mutedIconColor
                    text: "No skipped windows"
                }
            }

            Repeater {
                model: OskConfig.autoShowSkipWindowClasses
                delegate: DropdownMenuItem {
                    id: skippedWindowRow
                    required property string modelData

                    implicitHeight: 46
                    showSeparator: false

                    StyledText {
                        anchors.centerIn: undefined
                        anchors.left: parent.left
                        anchors.leftMargin: 16
                        anchors.right: removeClassButton.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        horizontalAlignment: Text.AlignLeft
                        font.pixelSize: AppConstants.fontSize(15)
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: skippedWindowRow.modelData
                    }

                    WindowActionButton {
                        id: removeClassButton
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        iconName: "xmark"
                        action: () => OskConfig.removeAutoShowSkipWindowClass(skippedWindowRow.modelData)
                    }
                }
            }
        }
    }
}
