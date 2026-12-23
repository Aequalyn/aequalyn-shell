// A plugin's own settings rows, (plugins/<id>/.../SettingRow.qml), in their `roomy` size.
// They are shown at their natural size, so every plugin's settings read alike on
// its page. Put the rows inside; `rowWidth`
// is the width they are laid out at.
import QtQuick
import QtQuick.Layouts

Item {
    id: holder
    default property alias content: rowsCol.data
    readonly property bool ccPart: true
    readonly property real k: 1.0
    readonly property real rowWidth: width / k
    Layout.fillWidth: true
    implicitHeight: rowsCol.implicitHeight * k

    ColumnLayout {
        id: rowsCol
        width: holder.rowWidth
        scale: holder.k
        transformOrigin: Item.TopLeft
        spacing: 24
    }
}
