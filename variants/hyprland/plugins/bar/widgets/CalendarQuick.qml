// The calendar's quick panel (the clock and calendar widgets): the month, with a dot for every
// event of the calendars you added (CalendarEvents.qml), what is on the day you click, with its
// call to join, and back to today; last, the Clock page, where calendars are added.
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/plugins/bar"
import "root:/plugins/bar/quick"
import "root:/i18n"

QuickPopup {
    id: q
    required property var bar
    property date shown: new Date()
    property date picked: new Date()
    onOpenChanged: if (open) { q.shown = new Date(); q.picked = new Date(); CalendarEvents.around(q.shown) }
    onShownChanged: if (open) CalendarEvents.around(q.shown)
    readonly property var list: { CalendarEvents.events; return CalendarEvents.on(q.picked) }
    property date now: new Date()
    Timer { interval: 30000; repeat: true; running: q.visible; triggeredOnStart: true; onTriggered: q.now = new Date() }
    function step(m) { q.shown = new Date(q.shown.getFullYear(), q.shown.getMonth() + m, 1) }
    readonly property bool onToday: q.shown.getFullYear() === q.now.getFullYear() && q.shown.getMonth() === q.now.getMonth()

    glyph: "\u{F00ED}"
    title: Tr.date(q.now, "dddd d MMMM")
    sub: Tr.t("Week %1", [weekOf(q.now)])
    settingsLabel: "Clock settings"
    onSettingsClicked: { q.dismissed(); q.bar.openPage("clock") }
    function weekOf(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        const day = t.getUTCDay() || 7;
        t.setUTCDate(t.getUTCDate() + 4 - day);
        return Math.ceil(((t - new Date(Date.UTC(t.getUTCFullYear(), 0, 1))) / 86400000 + 1) / 7);
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        QuickRound { small: true; glyph: "\u{F0141}"; tip: "The month before"; onClicked: q.step(-1) }
        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: Tr.maybe(Tr.date(q.shown, "MMMM yyyy"))
            color: Quick.theme.textPrimary
            font.family: Quick.mono
            font.pixelSize: 13
            font.bold: true
        }
        QuickRound { small: true; glyph: "\u{F0142}"; tip: "The month after"; onClicked: q.step(1) }
    }
    GridLayout {
        Layout.fillWidth: true
        columns: 7
        columnSpacing: 2
        rowSpacing: 2
        Repeater {
            // Monday first, each day's short name in the desktop's language
            model: [1, 2, 3, 4, 5, 6, 0]
            delegate: Text {
                required property int modelData
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: { const n = Tr.locale.dayName(modelData, Locale.ShortFormat).replace(/\.$/, ""); return n.charAt(0).toUpperCase() + n.slice(1, 2); }
                color: Quick.theme.textMuted
                font.family: Quick.mono
                font.pixelSize: 10
            }
        }
        Repeater {
            model: 42
            delegate: Rectangle {
                id: cell
                required property int index
                readonly property int offset: (new Date(q.shown.getFullYear(), q.shown.getMonth(), 1).getDay() + 6) % 7
                readonly property date day: new Date(q.shown.getFullYear(), q.shown.getMonth(), index - offset + 1)
                readonly property bool inMonth: day.getMonth() === q.shown.getMonth()
                readonly property bool today: day.toDateString() === q.now.toDateString()
                Layout.fillWidth: true
                implicitHeight: 34
                radius: 8
                readonly property bool chosen: day.toDateString() === q.picked.toDateString()
                readonly property var marks: { CalendarEvents.events; return CalendarEvents.on(day).slice(0, 3) }
                color: today || chosen ? Quick.theme.bgSelected : cellArea.containsMouse ? Quick.theme.bgHover : "transparent"
                border.width: today || chosen ? 1 : 0
                border.color: chosen ? Quick.theme.accentPrimary : Quick.theme.bgBorder
                Row {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 4 }
                    spacing: 2
                    opacity: cell.inMonth ? 1 : 0.45
                    Repeater { model: cell.marks; Rectangle { required property var modelData; width: 4; height: 4; radius: 2; color: modelData.colour || Quick.theme.accentPrimary } }
                }
                Text {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: cell.marks.length ? -3 : 0
                    text: Tr.maybe(cell.day.getDate())
                    color: cell.today ? Quick.theme.accentPrimary : cell.inMonth ? Quick.theme.textPrimary : Quick.theme.textMuted
                    opacity: cell.inMonth ? 1 : 0.45
                    font.family: Quick.mono
                    font.pixelSize: 12
                    font.bold: cell.today
                }
                MouseArea { id: cellArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: q.picked = cell.day }
            }
        }
    }
    QuickWide {
        visible: !q.onToday
        glyph: "\u{F00F6}"
        label: "Back to today"
        onClicked: { q.shown = new Date(); q.picked = new Date() }
    }

    // ---- the day that is picked
    QuickLabel { visible: CalendarEvents.calendars.length > 0; text: q.picked.toDateString() === q.now.toDateString() ? "Today" : Tr.date(q.picked, "dddd d MMMM") }
    Text {
        visible: CalendarEvents.calendars.length > 0 && q.list.length === 0
        text: Tr.t("Nothing planned")
        color: Quick.theme.textMuted
        font.family: Quick.sans
        font.pixelSize: 12
    }
    ListView {
        id: day
        visible: count > 0
        Layout.fillWidth: true
        // four at a time, the rest a scroll away
        implicitHeight: Math.min(contentHeight, 4 * 50)
        clip: true
        spacing: 4
        boundsBehavior: Flickable.StopAtBounds
        model: q.list
        delegate: Rectangle {
            id: ev
            required property var modelData
            readonly property bool over: !modelData.allDay && modelData.end < q.now
            width: day.width
            height: 46
            radius: 8
            color: Quick.theme.bgSurface
            opacity: over ? 0.55 : 1
            Rectangle { x: 6; anchors.verticalCenter: parent.verticalCenter; width: 3; height: parent.height - 14; radius: 1.5; color: ev.modelData.colour || Quick.theme.accentPrimary }
            Column {
                anchors { left: parent.left; leftMargin: 17; right: call.visible ? call.left : parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                spacing: 2
                Text { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: ev.modelData.title || Tr.t("An event"); color: Quick.theme.textPrimary; font.family: Quick.sans; font.pixelSize: 12 }
                Text {
                    width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText
                    text: (ev.modelData.allDay ? Tr.t("All day") : Tr.date(ev.modelData.start, "HH:mm") + (ev.modelData.end > ev.modelData.start ? " – " + Tr.date(ev.modelData.end, "HH:mm") : "")) + (ev.modelData.place ? "  ·  " + ev.modelData.place : "")
                    color: Quick.theme.textMuted; font.family: Quick.sans; font.pixelSize: 11
                }
            }
            Rectangle {
                id: call
                visible: !!ev.modelData.call && !ev.over
                readonly property bool soon: CalendarEvents.joinable(ev.modelData, q.now)
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                width: joinText.implicitWidth + 22; height: 28; radius: 8
                color: soon ? Quick.theme.accentPrimary : callArea.containsMouse ? Quick.theme.bgHover : "transparent"
                border.width: soon ? 0 : 1
                border.color: Quick.theme.bgBorder
                Text { id: joinText; anchors.centerIn: parent; text: Tr.t("Join"); color: call.soon ? Quick.theme.bgBase : Quick.theme.textPrimary; font.family: Quick.sans; font.pixelSize: 12; font.bold: call.soon }
                MouseArea { id: callArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { CalendarEvents.join(ev.modelData); q.dismissed() } }
            }
        }
    }
    QuickWide {
        visible: CalendarEvents.calendars.length === 0
        glyph: "\u{F0415}"
        label: "Add a calendar"
        onClicked: { q.dismissed(); Quickshell.execDetached(["qs", "-p", Quickshell.shellDir, "ipc", "call", "aequalyn", "reveal", "clock", "Calendars"]) }
    }
}
