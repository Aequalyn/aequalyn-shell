// One of a few answers, as the shared row of joined buttons. `options` are strings
// or { key, label } objects; `setting` binds the choice to an AequalynSettings key,
// otherwise use `current` and `chosen`.
import QtQuick
import QtQuick.Layouts
import "root:/settings"
import "root:/i18n"

Item {
    id: c
    // off when a community plugin placed it: its texts stay as its creator wrote them (Tr.ours)
    property bool translated: Tr.ours(c)
    readonly property bool ccPart: true
    property var options: []
    property var current
    property string setting: ""
    signal chosen(var key)

    readonly property var value: setting !== "" ? AequalynSettings[setting] : current

    Layout.fillWidth: true
    implicitHeight: segments.implicitHeight


    CcSegments {

        translated: c.translated
        id: segments
        anchors.fill: parent
        enabled: c.enabled
        options: c.options
        current: c.value
        onChosen: key => {
            if (c.setting !== "") AequalynSettings.apply(c.setting, key);
            c.chosen(key);
        }
    }
}
