// "Label   (a) (b) (c)": one choice out of a few, as chips that wrap.
import QtQuick
import QtQuick.Layouts
import "root:/settings"
import "root:/i18n"

RowLayout {
    id: row
    property var theme
    property string font: AequalynSettings.monoFont
    property string label: ""
    property var options: []        // values
    property var labels: ({})       // value -> label (else the value itself)
    property var value
    property bool enabled: true
    signal picked(var value)

    Layout.fillWidth: true
    spacing: 10
    opacity: enabled ? 1 : 0.45

    Text {
        text: Tr.maybe(row.label)
        color: row.theme.textSecondary
        font.family: AequalynSettings.uiFont
        font.pixelSize: 12
        Layout.preferredWidth: 110
        Layout.alignment: Qt.AlignTop
        Layout.topMargin: 7
        elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
    }
    Flow {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: row.options
            delegate: Chip {
                required property var modelData
                theme: row.theme
                font: row.font
                compact: true
                text: row.labels[modelData] !== undefined ? row.labels[modelData] : String(modelData)
                selected: row.value === modelData
                onClicked: if (row.enabled) row.picked(modelData)
            }
        }
    }
}
