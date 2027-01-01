// One notification on screen, or several of the same sender as one: the newest in full, the
// others behind "+3". Three layouts (Control Center -> Notifications), all painted as the
// panels are, with their shape, surface and ornaments:
//   card      who sent it on top, then the message
//   compact   a large picture and the message beside it, framed in the accent colour
//   line      one line, for a glance
// Click: open it in its app. Right click: more (have it back later, keep this sender quiet,
// never show it).
// Hovering holds it.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "root:/settings"
import "root:/style"
import "root:/i18n"
import "js/Rules.js" as Rules

Rectangle {
    id: card
    required property var group          // { id, items }, newest first
    property var theme
    property string font: ""
    property bool typing: false          // the reply field wants the keyboard
    readonly property var cfg: NotificationService.cfg
    readonly property var n: group.items[0]
    readonly property int more: group.items.length - 1
    readonly property bool critical: n.urgency === NotificationUrgency.Critical
    readonly property color tone: critical ? theme.urgencyCritical
        : n.urgency === NotificationUrgency.Low ? theme.urgencyLow : theme.urgencyNormal
    readonly property string style: cfg.style
    readonly property bool compact: style === "compact"
    readonly property bool line: style === "line"
    readonly property bool plain: style === "card"
    readonly property real size: cfg.text === "small" ? 0.9 : cfg.text === "large" ? 1.2 : 1
    readonly property string said: cfg.hideText ? "" : n.body
    readonly property string titled: cfg.hideText ? (more > 0 ? Tr.t("%1 new messages", [more + 1]) : Tr.t("New message")) : n.summary
    property bool opened: false          // the older ones listed
    property bool managing: false        // the sender's own choices

    function px(v) { return Math.round(v * card.size) }
    // a path, a url, or the name of an icon that exists
    function picture(name) {
        const s = String(name || "")
        return s === "" ? "" : s[0] === "/" ? "file://" + s : s.indexOf(":") > 0 ? s : Quickshell.iconPath(s, true)
    }
    // some apps send their own icon as the picture: that is who they are, not what they show
    readonly property bool iconOnly: String(n.image).indexOf("image://icon/") === 0
    readonly property string shows: card.iconOnly ? "" : n.image
    readonly property string appPicture: {
        const own = card.picture(n.appIcon) || (card.iconOnly ? n.image : "")
        if (own !== "") return own
        const e = DesktopEntries.heuristicLookup(n.entry || n.appName)
        return e ? Quickshell.iconPath(e.icon, true) : ""
    }

    implicitHeight: box.implicitHeight + 2 * body.glow + (line ? 16 : 24)
    color: "transparent"
    PanelBody {
        id: body
        anchors.fill: parent
        z: -1
        endCap: card.line ? 28 : 48
        look: {
            const l = Object.assign({}, AequalynSettings.panelStyle("notifications"))
            if (card.compact || card.critical) {
                l.border = card.critical ? "custom" : "accent"
                l.borderColor = String(card.tone)
                l.borderWidth = Math.max(2, l.borderWidth || 1)
                if (l.lines === "none") l.lines = "solid"
            }
            return l
        }
        theme: card.theme
    }
    readonly property int side: body.reach + body.glow

    Accessible.role: Accessible.StaticText
    Accessible.name: (critical ? Tr.t("Important") + ": " : "") + n.source + ": " + titled

    HoverHandler { id: hover }
    readonly property bool held: hover.hovered || typing || managing
    onHeldChanged: card.hold()
    onGroupChanged: card.hold()
    function hold() { for (const x of card.group.items) if (x) x.hovered = card.held }

    // it comes in from the edge it sits at
    property int from: 0
    opacity: 0
    transform: Translate { id: slide; x: card.from }
    ParallelAnimation {
        running: true
        NumberAnimation { target: card; property: "opacity"; to: 1; duration: 180; easing.type: Easing.OutCubic }
        NumberAnimation { target: slide; property: "x"; to: 0; duration: 220; easing.type: Easing.OutCubic }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) card.managing = !card.managing
            else if (mouse.button === Qt.MiddleButton) card.close()
            else card.n.open()
        }
    }
    function close() { for (const x of card.group.items.slice()) x.dismiss() }

    component Words: Text {
        color: card.theme.textPrimary
        font.family: card.font
        font.pixelSize: card.px(12)
        textFormat: Text.PlainText
        elide: Text.ElideRight
    }
    component Pill: Rectangle {
        id: pill
        property string text: ""
        signal clicked()
        implicitWidth: Math.min(pillText.implicitWidth + 20, card.width - 60)
        implicitHeight: card.px(26)
        radius: 7
        color: pillArea.containsMouse ? card.theme.bgBorder : card.theme.bgSurface
        Accessible.role: Accessible.Button
        Accessible.name: pill.text
        Words {
            id: pillText
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width - 12)
            text: pill.text
            color: card.theme.accentPrimary
            font.pixelSize: card.px(11)
        }
        MouseArea {
            id: pillArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
        }
    }
    // the sender's picture (a face, a cover), else its app's icon, else a bell
    component Face: Item {
        id: face
        property int side: 16
        property bool full: true         // the message's own picture first
        readonly property string pic: face.full && card.shows !== "" ? card.shows : card.appPicture
        implicitWidth: side
        implicitHeight: side
        ClippingRectangle {
            anchors.fill: parent
            visible: face.pic !== "" && img.status !== Image.Error
            radius: Math.round(face.side / 5)
            color: "transparent"
            Image {
                id: img
                anchors.fill: parent
                source: face.pic
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: face.side * 2
                sourceSize.height: face.side * 2
                asynchronous: true
            }
        }
        Text {
            anchors.centerIn: parent
            visible: face.pic === "" || img.status === Image.Error
            text: card.critical ? "\u{F0026}" : "\u{F009A}"
            color: card.tone
            font.family: card.font
            font.pixelSize: Math.round(face.side * 0.85)
        }
    }

    Rectangle {  // how urgent it is, down the side
        visible: card.plain
        width: 3
        height: parent.height - 24 - 2 * body.glow
        radius: 2
        x: 6 + card.side
        anchors.verticalCenter: parent.verticalCenter
        color: card.tone
    }

    ColumnLayout {
        id: box
        x: (card.plain ? 16 : card.line ? 14 : 12) + card.side
        y: body.glow + (card.line ? 8 : 12)
        width: card.width - x - 12 - card.side
        spacing: 6

        // who sent it, how many, and the cross
        RowLayout {
            visible: card.plain
            Layout.fillWidth: true
            spacing: 8
            Face { visible: card.cfg.icons; side: card.px(16); full: false }
            Words {
                Layout.fillWidth: true
                text: card.n.source || Tr.t("Notification")
                color: card.theme.textMuted
                font.pixelSize: card.px(11)
            }
            Count {}
            Cross {}
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: card.line ? 8 : 12
            Face {
                visible: card.cfg.icons && !card.plain
                side: card.line ? card.px(18) : card.px(44)
                Layout.alignment: Qt.AlignTop
            }
            ColumnLayout {
                visible: !card.line
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 3
                Words {
                    visible: text !== ""
                    Layout.fillWidth: true
                    text: card.titled || (card.compact ? card.n.source : "")
                    font.pixelSize: card.px(13)
                    font.bold: true
                }
                Words {
                    visible: text !== ""
                    Layout.fillWidth: true
                    text: card.said
                    color: card.theme.textSecondary
                    wrapMode: Text.Wrap
                    maximumLineCount: hover.hovered ? 12 : 3
                }
                Words {
                    visible: card.compact && card.n.site !== ""
                    Layout.fillWidth: true
                    text: card.n.source
                    color: card.theme.textMuted
                    font.pixelSize: card.px(10)
                }
            }
            Face {
                visible: card.plain && card.cfg.icons && card.shows !== ""
                side: card.px(44)
                Layout.alignment: Qt.AlignTop
            }
            Words {
                visible: card.line
                Layout.maximumWidth: card.width * 0.5
                text: card.titled || card.n.source
                font.bold: true
            }
            Words {
                visible: card.line
                Layout.fillWidth: true
                text: card.said.replace(/\s+/g, " ")
                color: card.theme.textSecondary
            }
            Count { visible: !card.plain && card.more > 0 }
            Cross { visible: !card.plain && hover.hovered }
        }
        // the older ones of the same sender
        Repeater {
            model: card.opened ? card.group.items.slice(1, 7) : []
            Words {
                required property var modelData
                Layout.fillWidth: true
                text: card.cfg.hideText ? Tr.t("New message") : modelData ? [modelData.summary, modelData.body.replace(/\s+/g, " ")].filter(x => x !== "").join("  ·  ") : ""
                color: card.theme.textMuted
                font.pixelSize: card.px(11)
            }
        }
        Flow {
            visible: card.n.actions.length > 0 && !card.cfg.hideText
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: card.n.actions
                Pill {
                    required property var modelData
                    text: Tr.maybe(modelData.text || "")
                    onClicked: card.n.invokeAction(modelData.identifier)
                }
            }
        }
        // an answer, for the apps that take one here
        Rectangle {
            visible: card.n.canReply && !card.cfg.hideText
            Layout.fillWidth: true
            implicitHeight: card.px(30)
            radius: 7
            color: card.theme.bgSurface
            border.width: 1
            border.color: field.activeFocus ? card.theme.accentPrimary : card.theme.bgBorder
            TextInput {
                id: field
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                verticalAlignment: TextInput.AlignVCenter
                color: card.theme.textPrimary
                font.family: card.font
                font.pixelSize: card.px(12)
                clip: true
                onActiveFocusChanged: card.typing = activeFocus
                onAccepted: card.n.reply(text)
                Keys.onEscapePressed: { text = ""; focus = false }
                Words {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: field.text === ""
                    text: card.n.replyHint || Tr.t("Reply…")
                    color: card.theme.textMuted
                }
            }
        }
        Flow {
            visible: card.managing
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: [{ k: "hour", t: "In an hour" }, { k: "tonight", t: "Tonight" }, { k: "tomorrow", t: "Tomorrow" }].filter(x => card.managing && Rules.laterAt(x.k, new Date()) > 0)
                Pill {
                    required property var modelData
                    text: "\u{F0150} " + Tr.t(modelData.t)
                    onClicked: { const n = card.n; NotificationService.remind(n, modelData.k); n.dismiss() }
                }
            }
            Pill { text: Tr.t("Only in the history"); onClicked: { NotificationService.setRule(card.n.key, "quiet"); card.close() } }
            Pill { text: Tr.t("Never show"); onClicked: { NotificationService.setRule(card.n.key, "off"); card.close() } }
            Pill { text: Tr.t("Settings"); onClicked: { card.managing = false; Quickshell.execDetached(["qs", "-p", Quickshell.shellDir, "ipc", "call", "aequalyn", "page", "notifications"]) } }
        }
        // the time it has left
        Rectangle {
            visible: card.cfg.bar && card.n.stays > 0 && !card.line
            Layout.fillWidth: true
            implicitHeight: 2
            radius: 1
            color: card.theme.bgSurface
            Rectangle {
                id: left
                property real part: 1
                width: parent.width * part
                height: parent.height
                radius: 1
                color: card.tone
                opacity: 0.6
                readonly property bool counting: card.n.counting
                onCountingChanged: left.count()
                readonly property var whose: card.n
                onWhoseChanged: left.count()
                Component.onCompleted: left.count()
                function count() { run.stop(); left.part = 1; if (card.n.counting) run.start() }
                NumberAnimation { id: run; target: left; property: "part"; from: 1; to: 0; duration: Math.max(1, card.n.stays) }
            }
        }
    }

    component Count: Rectangle {
        visible: card.more > 0
        implicitWidth: countText.implicitWidth + 14
        implicitHeight: card.px(18)
        radius: height / 2
        color: countArea.containsMouse ? card.theme.bgBorder : card.theme.bgSurface
        Accessible.role: Accessible.Button
        Accessible.name: Tr.t("%1 more", [card.more])
        Words {
            id: countText
            anchors.centerIn: parent
            text: "+" + card.more
            color: card.tone
            font.pixelSize: card.px(10)
            font.bold: true
        }
        MouseArea {
            id: countArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: card.opened = !card.opened
        }
    }
    component Cross: Rectangle {
        implicitWidth: card.px(20)
        implicitHeight: card.px(20)
        radius: height / 2
        color: crossArea.containsMouse ? card.theme.bgBorder : "transparent"
        Accessible.role: Accessible.Button
        Accessible.name: Tr.t("Close")
        Text {
            anchors.centerIn: parent
            text: "\u{F0156}"
            color: crossArea.containsMouse ? card.theme.accentRed : card.theme.textMuted
            font.pixelSize: card.px(12)
            font.family: card.font
        }
        MouseArea {
            id: crossArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: card.close()
        }
    }
}
