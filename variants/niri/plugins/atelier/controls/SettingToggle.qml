// Label and hint with the switch beside them: the Control Center's own row (CcToggle).
import QtQuick
import QtQuick.Layouts
import "root:/settings"
import "root:/settings/center"
import "root:/i18n"

CcToggle {
    property var theme
    property string font: AequalynSettings.monoFont
    property string label: ""
    property string sublabel: ""
    title: label
    sub: sublabel
}
