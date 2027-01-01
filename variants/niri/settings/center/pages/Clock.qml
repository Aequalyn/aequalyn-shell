// Clock: the time zone, who sets the time, and how it shows on the bar. The zone and the time
// belong to the whole computer: aequalyn-clock changes them through the approval window.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/settings"
import "root:/plugins/bar"
import ".."
import "root:/i18n"

CcPage {
    id: page
    title: "Clock"
    sub: "Your time zone, and how the time shows on the bar."

    property date now: new Date()
    readonly property var calColours: ["#4fc3a1", "#5b8def", "#e0a63a", "#e06c75", "#b07de0"]
    property string calColour: calColours[CalendarEvents.calendars.length % calColours.length]
    Timer { interval: 1000; repeat: true; running: true; onTriggered: page.now = new Date() }
    function format(h24, seconds) {
        return (h24 ? "HH:mm" : "h:mm") + (seconds ? ":ss" : "") + (h24 ? "" : " AP");
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.maximumWidth: 460
        implicitHeight: 130
        radius: 16
        color: Cc.theme.bgSurface
        Column {
            anchors.centerIn: parent
            spacing: 4
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Tr.maybe(Tr.date(page.now, page.format(AequalynSettings.use24h, AequalynSettings.clockSeconds)))
                color: Cc.theme.textPrimary
                font.family: Cc.mono
                font.pixelSize: 44
                font.weight: Font.Medium
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Tr.maybe(Tr.date(page.now, "dddd d MMMM"))
                color: Cc.theme.textMuted
                font.family: Cc.sans
                font.pixelSize: 13
            }
        }
    }

    // ---- the time zone and the time ----------------------------------------------------
    property var clock: ({ zone: "", offset: 0, auto: true, canAuto: true, synced: false })
    property var zones: []
    property string said: ""
    property bool byHand: false
    // one for each part of the world, from west to east: the rest is a search away
    readonly property var central: ["America/Los_Angeles", "America/New_York", "America/Sao_Paulo", "UTC", "Europe/London",
        "Europe/Amsterdam", "Europe/Bucharest", "Asia/Dubai", "Asia/Kolkata", "Asia/Shanghai", "Asia/Tokyo", "Australia/Sydney"]
    function city(zone) {
        const z = String(zone), gmt = /^Etc\/GMT([+-])(\d+)$/.exec(z)
        if (gmt) return "UTC" + (gmt[1] === "-" ? "+" : "−") + gmt[2]
        return z.slice(z.lastIndexOf("/") + 1).replace(/_/g, " ")
    }
    function offsetText(m) {
        const a = Math.abs(m)
        return "UTC" + (m < 0 ? "−" : "+") + Math.floor(a / 60) + (a % 60 ? ":" + String(a % 60).padStart(2, "0") : "")
    }
    function timeIn(m) {
        const d = new Date(page.now.getTime() + (m + page.now.getTimezoneOffset()) * 60000)
        return Tr.date(d, page.format(AequalynSettings.use24h, false))
    }
    readonly property var found: {
        const q = zoneSearch.text.trim().toLowerCase().replace(/\s+/g, " ")
        if (q === "") return page.zones.filter(z => page.central.indexOf(z.zone) >= 0)
            .sort((a, b) => a.offset - b.offset || (a.zone < b.zone ? -1 : 1))
        const hits = page.zones.filter(z => (z.zone.toLowerCase().replace(/[_/]/g, " ") + " " + page.offsetText(z.offset).toLowerCase()).indexOf(q) >= 0)
        // an offset of one's own: "+2", "UTC-5"
        const own = /^(?:utc|gmt)? ?([+-]) ?(\d{1,2})$/.exec(q)
        if (own && Number(own[2]) >= 1 && Number(own[2]) <= (own[1] === "+" ? 14 : 12))
            hits.unshift({ zone: "Etc/GMT" + (own[1] === "+" ? "-" : "+") + own[2], offset: Number(own[2]) * (own[1] === "+" ? 60 : -60) })
        return hits.slice(0, 24)
    }
    function change(what, value) {
        if (applyProc.running) return
        page.said = "Waiting for your approval…"
        applyProc.command = ["aequalyn-clock", "apply", what, value]
        applyProc.running = true
    }
    Process {
        running: true
        command: ["aequalyn-clock", "status"]
        stdout: StdioCollector { onStreamFinished: { try { const d = JSON.parse(text); if (d.ok) page.clock = d } catch (e) {} } }
    }
    Process {
        running: true
        command: ["aequalyn-clock", "zones"]
        stdout: StdioCollector { onStreamFinished: { try { page.zones = JSON.parse(text).zones || [] } catch (e) {} } }
    }
    Process {
        id: applyProc
        stdout: StdioCollector {
            onStreamFinished: {
                let d = null
                try { d = JSON.parse(text) } catch (e) {}
                if (d && d.ok) {
                    page.clock = d
                    page.said = ""
                    page.byHand = false
                    zoneSearch.text = ""
                    Date.timeZoneUpdated()      // this shell's own clocks, at once
                    page.now = new Date()
                } else page.said = Tr.t("It could not be changed: %1", [Tr.maybe((d && d.error) || "the approval was not given")])
            }
        }
    }
    CcSection {
        title: "Time zone"
        hint: page.clock.zone === "" ? "" : Tr.t("Now %1 (%2).", [page.city(page.clock.zone), page.offsetText(page.clock.offset)])
        CcField {
            id: zoneSearch
            Layout.fillWidth: true
            placeholder: "Search a city, or an offset such as UTC+2"
        }
        CcNote { visible: page.said !== ""; text: page.said }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: page.found
                delegate: CcButton {
                    required property var modelData
                    translated: false
                    text: page.city(modelData.zone) + "  " + page.timeIn(modelData.offset)
                    primary: modelData.zone === page.clock.zone
                    enabled: !applyProc.running
                    onClicked: if (!primary) page.change("zone", modelData.zone)
                }
            }
        }
        CcNote { visible: page.zones.length > 0 && page.found.length === 0; text: "No time zone by that name. Try a larger city near you." }
    }
    CcSection {
        title: "Setting the time"
        CcToggle {
            visible: page.clock.canAuto
            title: "Set the time from the internet"
            sub: page.clock.auto && page.clock.synced ? "The clock is right to the second." : ""
            checked: page.clock.auto
            onToggled: v => page.change("auto", v ? "on" : "off")
        }
        CcRow {
            title: "Set it yourself"
            sub: "A time of your own; the internet's is then turned off."
            action: page.byHand ? "Cancel" : "Set"
            onActivated: { page.byHand = !page.byHand; if (page.byHand) ownTime.text = Qt.formatDateTime(page.now, "yyyy-MM-dd HH:mm") }
        }
        RowLayout {
            visible: page.byHand
            Layout.fillWidth: true
            CcField {
                id: ownTime
                Layout.fillWidth: true
                placeholder: "2026-12-31 18:30"
                onAccepted: page.change("time", ownTime.text.trim())
            }
            CcButton { text: "Set the time"; primary: true; enabled: !applyProc.running; onClicked: page.change("time", ownTime.text.trim()) }
        }
    }
    CcSection {
        title: "Hours"
        CcChoice {
            setting: "use24h"
            options: [
                { key: true, label: Tr.date(page.now, "HH:mm") + "  (" + Tr.t("24 hours") + ")" },
                { key: false, label: Tr.date(page.now, "h:mm AP") + "  (" + Tr.t("12 hours") + ")" }
            ]
        }
    }
    CcSection {
        CcToggle { setting: "clockSeconds"; title: "Show seconds" }
        CcToggle { setting: "showBarDate"; title: "Show the date on the bar" }
    }
    CcSection {
        title: "Date format"
        CcChoice {
            setting: "clockDateFormat"
            options: [
                { key: "ddd MMM d", label: "Tue Nov 16 — Short" },
                { key: "dddd, d MMMM", label: "Tuesday, 16 November — Long" },
                { key: "dd/MM/yyyy", label: "16/11/2026 — Day first" },
                { key: "MM/dd/yyyy", label: "11/16/2026 — Month first" },
                { key: "yyyy-MM-dd", label: "2026-11-16 — ISO" }
            ]
        }
    }
    CcSection {
        title: "Clock clicks"
        CcChoice {
            setting: "clockLeftClick"
            options: [
                { key: "calendar", label: "Left click opens the calendar" },
                { key: "clock-settings", label: "Left click opens clock settings" },
                { key: "nothing", label: "Left click does nothing" }
            ]
        }
        CcChoice {
            setting: "clockRightClick"
            options: [
                { key: "clock-settings", label: "Right click opens clock settings" },
                { key: "calendar", label: "Right click opens the calendar" },
                { key: "nothing", label: "Right click does nothing" }
            ]
        }
    }

    // ---- calendars: what shows under the clock, and when it reminds you --------------------
    CcSection {
        title: "Calendars"
        hint: "Google, Outlook, Nextcloud, iCloud and most others give a secret iCal link. Events show in the calendar on the bar; nothing is ever changed in them."
        Repeater {
            model: CalendarEvents.calendars
            CcRow {
                required property var modelData
                icon: "\u{F00ED}"
                title: modelData.name
                sub: modelData.error ? Tr.t("Last time it couldn't be read: %1", [Tr.maybe(modelData.error)]) : modelData.where
                action2: "Remove"
                danger2: true
                onActivated2: CalendarEvents.remove(modelData.id)
                Rectangle { implicitWidth: 12; implicitHeight: 12; radius: 6; color: modelData.colour || Cc.theme.accentPrimary }
            }
        }
        CcField { id: calLink; Layout.fillWidth: true; placeholder: "The calendar's link, or an .ics file"; onAccepted: addCalendar.clicked() }
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            CcField { id: calName; Layout.fillWidth: true; placeholder: "A name (optional)"; onAccepted: addCalendar.clicked() }
            Repeater {
                model: page.calColours
                Rectangle {
                    required property string modelData
                    readonly property bool picked: page.calColour === modelData
                    implicitWidth: 22; implicitHeight: 22; radius: 11
                    color: modelData
                    border.width: picked ? 2 : 0
                    border.color: Cc.theme.textPrimary
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: page.calColour = parent.modelData }
                }
            }
            CcButton {
                id: addCalendar
                text: CalendarEvents.busy ? "Reading…" : "Add"
                primary: true
                enabled: !CalendarEvents.busy
                onClicked: CalendarEvents.add(calName.text, calLink.text, page.calColour)
            }
        }
        CcNote { visible: CalendarEvents.said !== ""; text: CalendarEvents.said }
        Connections { target: CalendarEvents; function onAdded() { calLink.text = ""; calName.text = ""; page.calColour = page.calColours[CalendarEvents.calendars.length % page.calColours.length] } }
    }
    CcSection {
        visible: CalendarEvents.calendars.length > 0
        title: "Remind me"
        hint: "With a button to join, when the event has a call."
        CcSegments {
            options: [{ key: "-1", label: "Never" }, { key: "0", label: "When it starts" }, { key: "5", label: "5 min before" }, { key: "10", label: "10 min before" }, { key: "30", label: "30 min before" }]
            current: String(CalendarEvents.remind)
            onChosen: key => CalendarEvents.setRemind(Number(key))
        }
    }
    CcToggle { setting: "showClock"; title: "Clock on the bar" }
}
