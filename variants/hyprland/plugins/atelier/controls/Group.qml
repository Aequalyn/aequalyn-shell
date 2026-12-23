// A titled group of settings on the bar, dock and picker pages: the Control Center's
// section (CcSection), so its topic is on the left and its settings are beside it.
import QtQuick
import QtQuick.Layouts
import "root:/settings"
import "root:/settings/center"
import "root:/i18n"

CcSection {
    property var theme
    property string font: AequalynSettings.monoFont
    property string icon: ""        // kept for the pages that name one; a section shows none
    property string sub: ""
    hint: sub
}
