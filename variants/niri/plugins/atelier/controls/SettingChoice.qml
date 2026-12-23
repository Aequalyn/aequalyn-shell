// "Label" above a full-width row of joined buttons: one choice out of a few.
import QtQuick
import QtQuick.Layouts
import "root:/settings"
import "root:/settings/center"
import "root:/i18n"

ColumnLayout {
    id: row
    property var theme
    property string font: AequalynSettings.monoFont
    property string label: ""
    property var options: []        // values
    property var labels: ({})       // value -> label (else the value itself)
    property var value
    signal picked(var value)
    readonly property bool ccPart: true

    Layout.fillWidth: true
    spacing: 9

    Text {
        visible: row.label !== ""
        opacity: row.enabled ? 1 : 0.4
        text: Tr.maybe(row.label)
        color: Cc.theme.textPrimary
        font.family: Cc.sans
        font.pixelSize: Cc.nameSize
        font.weight: Font.DemiBold
        wrapMode: Text.Wrap
        Layout.fillWidth: true
    }
    ChoiceTrack {
        options: row.options
        labels: row.labels
        value: row.value
        onPicked: v => row.picked(v)
    }
}
