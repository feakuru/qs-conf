import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Edits one of AppConstants' colours for the current theme mode (see
// ShellSettings.colors), on ColorSettingsPage: hue, saturation, lightness and
// opacity sliders, a hex field and a few presets. Every change applies right
// away; "Undo changes" goes back to the colour it had when it was opened.
ColumnLayout {
    id: colorEditor

    // The AppConstants property name, its label and description.
    property string colorKey: ""
    property string label: ""
    property string description: ""

    signal backRequested

    // The edited colour: hue 0-359, the rest 0-100. Kept here rather than
    // read back from the colour, which loses the hue of greys.
    property int hue: 0
    property int saturation: 0
    property int lightness: 0
    property int alpha: 100
    // The saved colour when the editor was opened (or the theme changed),
    // undefined if it was the default.
    property var originalColor: undefined

    readonly property color editedColor: Qt.hsla(hue / 360, saturation / 100, lightness / 100, alpha / 100)
    readonly property bool isCustom: ShellSettings.colors[colorKey] !== undefined
    readonly property var presets: ["#FFFFFF", "#9E9E9E", "#000000", "#E53935", "#FB8C00", "#FDD835", "#43A047", "#00ACC1", "#1E88E5", "#8E24AA"]

    // Starts from the colour in use.
    function load() {
        if (colorEditor.colorKey === "") {
            return;
        }
        colorEditor.originalColor = ShellSettings.colors[colorEditor.colorKey];
        colorEditor.setFields(AppConstants[colorEditor.colorKey]);
    }

    function setFields(color) {
        // Greys have no hue (-1); the slider keeps its own.
        if (color.hslHue >= 0) {
            colorEditor.hue = Math.round(color.hslHue * 360) % 360;
        }
        colorEditor.saturation = Math.round(color.hslSaturation * 100);
        colorEditor.lightness = Math.round(color.hslLightness * 100);
        colorEditor.alpha = Math.round(color.a * 100);
    }

    function apply() {
        ShellSettings.setColor(colorEditor.colorKey, colorEditor.editedColor.toString());
    }

    // Keeps the opacity.
    function applyPreset(hex) {
        let alpha = colorEditor.alpha;
        colorEditor.setFields(colorEditor.parseHex(hex));
        colorEditor.alpha = alpha;
        colorEditor.apply();
    }

    // "#RRGGBB" or "#AARRGGBB" (the "#" is optional), or null.
    function parseHex(text) {
        let match = /^#?([0-9a-f]{6}|[0-9a-f]{8})$/i.exec(text.trim());
        if (!match) {
            return null;
        }
        let digits = match[1].length === 6 ? "FF" + match[1] : match[1];
        let channel = index => parseInt(digits.slice(index * 2, index * 2 + 2), 16) / 255;
        return Qt.rgba(channel(1), channel(2), channel(3), channel(0));
    }

    function applyHex(text) {
        let color = colorEditor.parseHex(text);
        // Also called when the field just loses focus, which mustn't save
        // an unchanged default as a custom colour.
        if (color && color.toString() !== colorEditor.editedColor.toString()) {
            colorEditor.setFields(color);
            colorEditor.apply();
        }
        hexField.text = Qt.binding(() => colorEditor.editedColor.toString().toUpperCase());
    }

    function undo() {
        if (colorEditor.originalColor === undefined) {
            ShellSettings.resetColor(colorEditor.colorKey);
        } else {
            ShellSettings.setColor(colorEditor.colorKey, colorEditor.originalColor);
        }
        colorEditor.setFields(AppConstants[colorEditor.colorKey]);
    }

    function resetToDefault() {
        ShellSettings.resetColor(colorEditor.colorKey);
        colorEditor.setFields(AppConstants[colorEditor.colorKey]);
    }

    function focusInitial() {
        backButton.forceActiveFocus(Qt.ShortcutFocusReason);
    }

    onColorKeyChanged: colorEditor.load()
    onVisibleChanged: {
        if (visible) {
            Qt.callLater(colorEditor.focusInitial);
        }
    }

    // The other theme has its own colours. Loaded once AppConstants has
    // switched to them.
    Connections {
        target: ShellSettings
        function onColorModeChanged() {
            Qt.callLater(colorEditor.load);
        }
    }

    spacing: 0

    // Back, and which colour this is.
    RowLayout {
        Layout.fillWidth: true
        spacing: 0

        IconMenuItem {
            id: backButton
            Layout.fillWidth: false
            implicitWidth: 60
            implicitHeight: 64
            showSeparator: false
            iconNames: ["arrow-left"]
            action: () => colorEditor.backRequested()
        }

        Column {
            Layout.fillWidth: true
            Layout.rightMargin: 16
            spacing: 2

            StyledText {
                anchors.centerIn: undefined
                width: parent.width
                horizontalAlignment: Text.AlignLeft
                font.pixelSize: AppConstants.fontSize(18)
                bold: true
                elide: Text.ElideRight
                text: colorEditor.label
            }

            StyledText {
                anchors.centerIn: undefined
                width: parent.width
                horizontalAlignment: Text.AlignLeft
                font.pixelSize: AppConstants.fontSize(13)
                color: AppConstants.mutedIconColor
                elide: Text.ElideRight
                text: colorEditor.description
            }
        }
    }

    Separator {
        vertical: false
        thickness: 1
        Layout.fillWidth: true
    }

    // The colour and its hex code.
    RowLayout {
        Layout.fillWidth: true
        Layout.margins: 12
        spacing: 12

        ColorSwatch {
            implicitWidth: 96
            implicitHeight: 56
            color: colorEditor.editedColor
        }

        TextField {
            id: hexField
            Layout.fillWidth: true
            implicitHeight: 48
            font.pixelSize: AppConstants.fontSize(17)
            font.family: AppConstants.defaultFont
            font.weight: AppConstants.fontWeight
            placeholderText: "#RRGGBB or #AARRGGBB"
            validator: RegularExpressionValidator {
                regularExpression: /#?[0-9a-fA-F]{0,8}/
            }
            text: colorEditor.editedColor.toString().toUpperCase()
            activeFocusOnTab: true
            // Enter or leaving the field.
            onEditingFinished: colorEditor.applyHex(text)
        }
    }

    SliderMenuItem {
        implicitHeight: 52
        from: 0
        to: 359
        step: 5
        value: colorEditor.hue
        text: `Hue ${shownValue}°`
        barColor: Qt.hsla(colorEditor.hue / 360, 1, 0.5, 0.6)
        onMoved: value => {
            colorEditor.hue = value;
            colorEditor.apply();
        }
    }

    SliderMenuItem {
        implicitHeight: 52
        value: colorEditor.saturation
        text: `Saturation ${shownValue}%`
        barColor: Qt.hsla(colorEditor.hue / 360, colorEditor.saturation / 100, 0.5, 0.6)
        onMoved: value => {
            colorEditor.saturation = value;
            colorEditor.apply();
        }
    }

    SliderMenuItem {
        implicitHeight: 52
        value: colorEditor.lightness
        text: `Lightness ${shownValue}%`
        barColor: Qt.hsla(colorEditor.hue / 360, colorEditor.saturation / 100, colorEditor.lightness / 100, 0.6)
        onMoved: value => {
            colorEditor.lightness = value;
            colorEditor.apply();
        }
    }

    SliderMenuItem {
        implicitHeight: 52
        value: colorEditor.alpha
        text: `Opacity ${shownValue}%`
        barColor: colorEditor.editedColor
        onMoved: value => {
            colorEditor.alpha = value;
            colorEditor.apply();
        }
    }

    // Presets: tapping one keeps the opacity.
    Row {
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 10
        Layout.bottomMargin: 10
        spacing: 8

        Repeater {
            model: colorEditor.presets
            delegate: ColorSwatch {
                required property string modelData

                width: 44
                height: 44
                color: modelData
                action: () => colorEditor.applyPreset(modelData)
            }
        }
    }

    Item {
        Layout.fillHeight: true
    }

    Separator {
        vertical: false
        thickness: 1
        Layout.fillWidth: true
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 0

        IconMenuItem {
            implicitHeight: 52
            showSeparator: false
            opacity: ShellSettings.colors[colorEditor.colorKey] !== colorEditor.originalColor ? 1 : 0.4
            iconNames: ["clock-rotate-left"]
            text: "Undo changes"
            textPixelSize: 16
            action: () => colorEditor.undo()
        }

        Separator {
            thickness: 1
        }

        IconMenuItem {
            implicitHeight: 52
            showSeparator: false
            opacity: colorEditor.isCustom ? 1 : 0.4
            iconNames: ["rotate-left"]
            text: "Reset to default"
            textPixelSize: 16
            action: () => colorEditor.resetToDefault()
        }
    }
}
