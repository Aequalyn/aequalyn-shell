// An amount: drag the bar, or step it with − and +. The bar is compact: a quiet
// track, an accent fill and a small accent knob with a surface edge.
// The value is saved when you let go, so commands behind a setting run once, not on
// every pixel. `setting` binds it to an AequalynSettings key; otherwise use `value`
// and `committed` (and `moved` for something that should follow the drag, like volume).
import QtQuick
import QtQuick.Layouts
import "root:/settings"
import "root:/i18n"

Rectangle {
    id: s
    // off when a community plugin placed it: its texts stay as its creator wrote them (Tr.ours)
    property bool translated: Tr.ours(s)
    property string title: ""
    property string sub: ""
    property string setting: ""
    property real value: 0
    property real from: 0
    property real to: 100
    property real step: 1
    property string unit: ""
    property int decimals: 0
    property string zeroText: ""       // shown instead of 0, when 0 means "automatic"
    property var format: null          // value -> text, for anything else
    signal committed(real value)
    signal moved(real value)

    property bool dragging: false
    property real dragValue: 0
    readonly property real current: dragging ? dragValue : (setting !== "" ? Number(AequalynSettings[setting]) : value)
    readonly property real frac: to === from ? 0 : Math.max(0, Math.min(1, (current - from) / (to - from)))

    function snap(v) {
        v = Math.max(from, Math.min(to, v));
        return Number((from + Math.round((v - from) / step) * step).toFixed(4));
    }
    function commit(v) {
        v = snap(v);
        if (setting !== "") AequalynSettings.apply(setting, v);
        committed(v);
    }
    function text(v) {
        if (format) return format(v);
        if (zeroText !== "" && v === 0) return zeroText;
        return v.toFixed(decimals) + unit;
    }

    Layout.fillWidth: true
    implicitHeight: above + col.implicitHeight
    color: "transparent"
    readonly property int control: Cc.controlWidth(s.width)
    opacity: enabled ? 1 : 0.4
    readonly property bool ccPart: true
    // the pattern (Cc.qml): a row of its section, or a topic of its own on a page
    property var section: null
    readonly property bool lined: !section && !!parent && parent.ccBody === true && !Cc.leads(s)
    readonly property int above: lined ? 24 : 0
    Component.onCompleted: { s.section = Cc.sectionOf(s); if (s.section) s.section.rows++; }
    Component.onDestruction: { try { if (s.section) s.section.rows--; } catch (e) {} }
    // on its own on a page: a hairline above, as a topic has
    Rectangle {
        visible: s.lined
        width: parent.width
        height: 1
        color: Cc.alpha(Cc.theme.textPrimary, 0.09)
    }

    GridLayout {
        id: col
        y: s.above
        width: parent.width
        columns: s.control > 0 ? 2 : 1
        columnSpacing: Cc.columnGap
        rowSpacing: 10
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            Text {
                text: Tr.maybeIf(s.translated, s.title)
                color: Cc.theme.textPrimary
                font.family: Cc.sans
                font.pixelSize: Cc.nameSize
                font.weight: Font.DemiBold
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }
            Text {
                visible: s.sub !== ""
                text: Tr.maybeIf(s.translated, s.sub)
                color: Cc.quiet
                font.family: Cc.sans
                font.pixelSize: Cc.hintSize
                lineHeight: 1.2
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }
        }
        RowLayout {
            Layout.fillWidth: s.control === 0
            Layout.preferredWidth: s.control > 0 ? s.control : -1
            Layout.maximumWidth: s.control > 0 ? s.control : Number.POSITIVE_INFINITY
            spacing: 10
            StepButton { label: "−"; onClicked: s.commit(s.current - s.step) }
            Item {
                id: track
                Layout.fillWidth: true
                implicitHeight: 20
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 6
                    radius: 3
                    color: Cc.alpha(Cc.theme.textPrimary, 0.12)
                    Rectangle {
                        width: Math.max(6, parent.width * s.frac)
                        height: parent.height
                        radius: 3
                        color: Cc.theme.accentPrimary
                    }
                }
                Rectangle {
                    width: 16; height: 16; radius: 8
                    anchors.verticalCenter: parent.verticalCenter
                    x: s.frac * (track.width - width)
                    color: Cc.theme.accentPrimary
                    border.color: Cc.theme.bgSurface
                    border.width: 2
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: s.enabled
                    preventStealing: true
                    cursorShape: Qt.PointingHandCursor
                    function at(x) { return s.snap(s.from + Math.max(0, Math.min(1, (x - 8) / Math.max(1, track.width - 16))) * (s.to - s.from)); }
                    onPressed: m => { s.dragValue = at(m.x); s.dragging = true; s.moved(s.dragValue); }
                    onPositionChanged: m => { if (s.dragging) { s.dragValue = at(m.x); s.moved(s.dragValue); } }
                    onReleased: { s.dragging = false; s.commit(s.dragValue); }
                    onCanceled: s.dragging = false
                }
            }
            StepButton { label: "+"; onClicked: s.commit(s.current + s.step) }
            Text {
                text: s.text(s.current)
                color: Cc.theme.accentPrimary
                font.family: Cc.mono
                font.pixelSize: 14
                font.bold: true
                horizontalAlignment: Text.AlignRight
                Layout.minimumWidth: 58
            }
        }
    }

    component StepButton: Rectangle {
        id: sb
        property string label: ""
        signal clicked()
        implicitWidth: 32
        implicitHeight: 32
        radius: 8
        color: Cc.alpha(Cc.theme.textPrimary, sbArea.containsMouse ? 0.16 : 0.08)
        Text {
            anchors.centerIn: parent
            text: Tr.maybeIf(s.translated, sb.label)
            color: Cc.theme.textPrimary
            opacity: 0.85
            font.family: Cc.mono
            font.pixelSize: 15
            font.weight: Font.DemiBold
        }
        MouseArea {
            id: sbArea
            anchors.fill: parent
            hoverEnabled: true
            enabled: s.enabled
            cursorShape: Qt.PointingHandCursor
            onClicked: sb.clicked()
        }
    }
}
