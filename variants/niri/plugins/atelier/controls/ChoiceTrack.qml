// A row of joined buttons: one choice, filled with the accent (CcSegments).
import QtQuick
import QtQuick.Layouts
import "root:/settings"
import "root:/settings/center"
import "root:/i18n"

CcSegments {
    id: track
    property var theme
    property string font: AequalynSettings.monoFont
    property var labels: ({})
    property var value
    signal picked(var value)

    function labelAt(i) {
        const o = track.options[i];
        return Tr.maybe(track.labels[o] !== undefined ? String(track.labels[o]) : String(o));
    }
    current: value
    onChosen: key => track.picked(key)
}
