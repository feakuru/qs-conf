import QtQuick

// The shell's text, in the font, weight and size chosen in SettingsWindow:
// sizes go through AppConstants.fontSize(). For emphasis, set `bold` rather
// than font.bold, which would fight with the chosen weight.
Text {
    property bool bold: false

    anchors.centerIn: parent
    font.pixelSize: AppConstants.fontSize(22)
    font.family: AppConstants.defaultFont
    font.weight: bold ? AppConstants.boldFontWeight : AppConstants.fontWeight
    color: AppConstants.styledTextColor
    style: Text.Outline
    styleColor: AppConstants.styledTextOutlineColor
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
