// What a run prints, as a terminal shows it, with the field that answers it and its buttons:
// in the live panel (LiveTask.qml) and on a page of the Control Center (Updates).
import QtQuick
import QtQuick.Layouts
import "root:/settings"
import "root:/i18n"

ColumnLayout {
    id: view
    property var theme: null
    property var run: LiveRuns.front
    spacing: 8

    // behind the log, the field and the buttons
    property color c_base: theme ? theme.bgBase : "#0e1718"
    readonly property color c_text: theme ? theme.textPrimary : "#e0e1e5"
    readonly property color c_muted: theme ? theme.textMuted : "#6c7274"
    readonly property color c_accent: theme ? theme.accentPrimary : "#4fc1b0"
    readonly property color c_red: theme ? theme.accentRed : "#ef6b73"
    function tint(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
    readonly property bool alive: !!view.run && view.run.phase === "running"

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 8
        color: view.c_base
        clip: true
        ListView {
            id: log
            anchors.fill: parent
            anchors.margins: 8
            model: view.run ? view.run.rows : null
            boundsBehavior: Flickable.StopAtBounds
            reuseItems: true
            // it follows what is printed, until you scroll up to read
            property bool follow: true
            onMovementEnded: follow = atYEnd
            function toEnd() { if (follow && count > 0) { forceLayout(); positionViewAtEnd() } }
            onCountChanged: Qt.callLater(toEnd)
            onModelChanged: { follow = true; Qt.callLater(toEnd) }
            onHeightChanged: Qt.callLater(toEnd)
            Connections {
                target: view.run
                function onFlushed() { Qt.callLater(log.toEnd) }
            }
            delegate: Text {
                required property string line
                width: log.width
                text: Tr.maybe(line === "" ? " " : line)
                color: /error|failed|fatal|not found|denied|out of memory/i.test(line) ? view.c_red : view.c_text
                font.family: "monospace"
                font.pixelSize: 11
                wrapMode: Text.WrapAnywhere
                textFormat: Text.PlainText
            }
        }
        Text {
            anchors.centerIn: parent
            width: parent.width - 24
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            visible: !!view.run && view.run.phase === "waiting"
            text: Tr.t("Starts when the %1 run before it is through", [view.run ? view.run.lane : ""])
            color: view.c_muted
            font.pixelSize: 12
        }
    }
    Text {
        visible: !!view.run && view.run.outOfMemory
        Layout.fillWidth: true
        text: Tr.maybe("It needed more memory than a run may use, so it was stopped before it could slow the desktop down. Allow more in Control Center, Updates, and try again.")
        color: view.c_red
        font.pixelSize: 12
        wrapMode: Text.WordWrap
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        Rectangle {  // what the command asks: an answer, a choice, a password
            Layout.fillWidth: true
            implicitHeight: 32
            radius: 8
            color: view.c_base
            border.width: 1
            border.color: field.activeFocus ? view.c_accent : view.tint(view.c_text, 0.12)
            opacity: view.alive ? 1 : 0.5
            TextInput {
                id: field
                anchors.fill: parent
                anchors.leftMargin: 10; anchors.rightMargin: 10
                verticalAlignment: TextInput.AlignVCenter
                enabled: view.alive
                color: view.c_text
                font.pixelSize: 12
                clip: true
                echoMode: view.run && view.run.secret ? TextInput.Password : TextInput.Normal
                onAccepted: { if (view.run) view.run.send(text); text = ""; log.follow = true }
                Text {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: !field.text && !field.activeFocus
                    text: Tr.maybe(view.run && view.run.secret ? "Type the password and press Enter" : "Answer here and press Enter (y, n, a number…)")
                    color: view.c_muted; font.pixelSize: 12
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                }
            }
        }
        Repeater {
            model: !view.run ? []
                 : view.run.phase !== "done" ? [["Stop", "stop"]]
                 : view.run.code > 0 ? [["Try again", "again"], ["Open in a terminal", "term"], ["Copy the log", "copy"], ["Close", "close"]]
                 : [["Copy the log", "copy"], ["Close", "close"]]
            delegate: Rectangle {
                required property var modelData
                implicitHeight: 32
                implicitWidth: label.implicitWidth + 22
                radius: 8
                color: area.containsMouse ? view.tint(view.c_accent, 0.18) : view.c_base
                border.width: 1
                border.color: view.tint(view.c_text, 0.12)
                Text { id: label; anchors.centerIn: parent; text: Tr.maybe(modelData[0]); color: view.c_text; font.pixelSize: 12 }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const a = modelData[1], t = view.run
                        if (a === "stop") t.stop()
                        else if (a === "again") t.again()
                        else if (a === "term") LiveRuns.inTerminal(t)
                        else if (a === "copy") LiveRuns.copyLog(t)
                        else LiveRuns.closeTab(t)
                    }
                }
            }
        }
    }
}
