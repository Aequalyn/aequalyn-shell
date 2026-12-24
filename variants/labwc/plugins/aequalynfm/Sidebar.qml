import QtQuick
import Quickshell.Widgets
import "root:/plugins/aequalynfm/compat"
import "root:/i18n"
import "root:/style/FilesLook.js" as FilesLook

// where to go: home, recent and trash, the home folders, bookmarks (gtk's own
// list, shared with every other file manager), this computer and its drives.
// each row wears its place's glyph, the emblem on that folder's own icon; one
// pill glides to the row you are in. every row takes drops; the trash row
// trashes what lands on it. a row dragged up or down goes elsewhere in its section,
// a heading takes its whole section along, and a folder dropped on Bookmarks is one
Item {
    id: side

    required property var app
    required property var win
    readonly property string here: side.win.tab ? side.win.tab.path : ""
    // the row the pill sits under, or none when the folder has no row
    property Item activeRow: null
    readonly property real rowH: Theme.dp(Wear.size.place)
    // the sidebar's own width: shown or hidden it keeps it and slides, so
    // nothing in it is squeezed or cut while it goes
    readonly property real fullW: Theme.dp(Wear.cfg.sidebarWidth)

    // a row going dark lets go only once the rows have all been told: going to a
    // row further down, the one above hears first, and letting go there made
    // the pill vanish and reappear instead of gliding
    function letGo(p) {
        if (side.activeRow === p && !p.on)
            side.activeRow = null;

    }

    // ---- the order, as it was dragged
    readonly property var order: side.app.prefs.placeOrder || ({})
    readonly property var sectionOrder: FilesLook.ordered(FilesLook.sections, side.order.sections, function(k) {
        return k;
    })
    readonly property var sectionItems: ({
        "folders": foldersPart,
        "bookmarks": bookmarksPart,
        "devices": devicesPart,
        "network": networkPart
    })
    readonly property var tops: FilesLook.ordered(["home", "recent", "trash"], side.order.top, function(k) {
        return k;
    })
    readonly property var folders: FilesLook.ordered(side.app.places, side.order.folders, side.keyOf)
    // drives here, and shares on other computers, apart
    readonly property var devices: FilesLook.ordered(side.app.volumes.filter(function(v) {
        return !v.remote;
    }), side.order.devices, side.keyOf)
    readonly property var shares: FilesLook.ordered(side.app.volumes.filter(function(v) {
        return v.remote === true;
    }), side.order.network, side.keyOf)

    // a drive keeps its key whether it is mounted or not
    function keyOf(x) {
        return typeof x === "string" ? x : x.key || x.id || x.path;
    }

    function rowsOf(section) {
        return section === "top" ? side.tops : section === "folders" ? side.folders : section === "bookmarks" ? side.bookmarks : section === "devices" ? side.devices : section === "network" ? side.shares : side.sectionOrder;
    }

    function sectionTop(key) {
        var y = topPart.y + topPart.height;
        for (var i = 0; i < side.sectionOrder.length && side.sectionOrder[i] !== key; i++) y += side.sectionItems[side.sectionOrder[i]].height
        return y;
    }

    // ---- what is being dragged: a row of a section, or one of the "sections"
    property string dragIn: ""
    property int dragFrom: -1
    property int dragTo: -1
    // how far from its place it is, and the room it takes
    property real dragBy: 0
    property real dragSize: 0
    // the others make room gliding, but land in their new places at once
    property bool making: false
    // the press now ending was a drag, so it is no click
    property bool dragged: false
    property real pressY: 0
    // the pointer, down from the top of what is seen
    property real pointerY: 0

    function press(area, mouse) {
        if (settle.running) {
            settle.stop();
            side.commit();
        }
        side.dragged = false;
        side.pressY = area.mapToItem(list, mouse.x, mouse.y).y;
        // the list must not take a mouse's drag for its own scrolling; a finger's it may
        area.preventStealing = mouse.source === Qt.MouseEventNotSynthesized;
    }

    function pull(area, mouse, section, at) {
        if (!(mouse.buttons & Qt.LeftButton) || settle.running)
            return ;

        var y = area.mapToItem(list, mouse.x, mouse.y).y;
        if (side.dragIn === "") {
            if (side.dragged || at < 0 || side.rowsOf(section).length < 2 || Math.abs(y - side.pressY) < Theme.dp(7))
                return ;

            side.dragged = true;
            side.dragFrom = at;
            side.dragTo = at;
            side.dragBy = 0;
            side.dragSize = section === "sections" ? side.sectionItems[side.sectionOrder[at]].height : side.rowH;
            side.making = true;
            side.dragIn = section;
        }
        side.pointerY = y - scroll.contentY;
        side.follow(y);
    }

    function follow(y) {
        var from = side.dragFrom, to = from;
        if (side.dragIn !== "sections") {
            side.dragBy = Math.max(-from * side.rowH, Math.min((side.rowsOf(side.dragIn).length - 1 - from) * side.rowH, y - side.pressY));
            side.dragTo = from + Math.round(side.dragBy / side.rowH);
            return ;
        }
        var top = side.sectionTop(side.sectionOrder[from]);
        var first = side.sectionTop(side.sectionOrder[0]);
        side.dragBy = Math.max(first - top, Math.min(list.height - side.dragSize - top, y - side.pressY));
        for (var i = 0; i < side.sectionOrder.length; i++) {
            var mid = side.sectionTop(side.sectionOrder[i]) + side.sectionItems[side.sectionOrder[i]].height / 2;
            if (i < from && top + side.dragBy < mid)
                to = Math.min(to, i);
            else if (i > from && top + side.dragBy + side.dragSize > mid)
                to = Math.max(to, i);
        }
        side.dragTo = to;
    }

    function shiftOf(section, at) {
        if (section === "" || side.dragIn !== section)
            return 0;

        return at > side.dragFrom && at <= side.dragTo ? -side.dragSize : at < side.dragFrom && at >= side.dragTo ? side.dragSize : 0;
    }

    function release(back) {
        if (side.dragIn === "" || settle.running)
            return ;

        if (back)
            side.dragTo = side.dragFrom;

        var by = 0;
        var step = side.dragTo > side.dragFrom ? 1 : -1;
        for (var i = side.dragFrom; i !== side.dragTo; i += step) by += step * (side.dragIn === "sections" ? side.sectionItems[side.sectionOrder[i + step]].height : side.rowH)
        settle.to = by;
        settle.restart();
    }

    // it lands: the order is kept, and everything is in its place without a glide
    function commit() {
        var section = side.dragIn, from = side.dragFrom, to = side.dragTo;
        side.making = false;
        glider.settled = false;
        side.dragIn = "";
        side.dragFrom = -1;
        side.dragTo = -1;
        side.dragBy = 0;
        if (section !== "" && from !== to)
            side.arrange(section, FilesLook.moved(side.rowsOf(section), from, to));

        Qt.callLater(glider.follow, false);
    }

    function arrange(section, rows) {
        if (section === "bookmarks") {
            // shown at once; the file is every file manager's, so the daemon writes it
            side.app.bookmarks = FilesLook.refill(side.app.bookmarks, rows);
            side.app.call("bookmarkOrder", {
                "uris": side.app.bookmarks.map(function(b) {
                    return b.uri;
                })
            });
            return ;
        }
        var next = Object.assign({}, side.order);
        next[section] = FilesLook.remember(next[section], rows.map(side.keyOf));
        side.app.prefs.placeOrder = next;
    }

    NumberAnimation {
        id: settle

        target: side
        property: "dragBy"
        duration: Theme.ms(140)
        easing.type: Easing.OutCubic
        onFinished: side.commit()
    }

    // held near an edge, the list comes along
    Timer {
        readonly property real zone: Theme.dp(30)
        readonly property real by: side.pointerY < zone ? side.pointerY - zone : side.pointerY > scroll.height - zone ? side.pointerY - scroll.height + zone : 0

        interval: 16
        repeat: true
        running: side.dragIn !== "" && !settle.running && by !== 0
        onTriggered: {
            var maxY = Math.max(0, scroll.contentHeight - scroll.height);
            scroll.contentY = Math.max(0, Math.min(maxY, scroll.contentY + Math.max(-12, Math.min(12, by * 0.35))));
            side.follow(side.pointerY + scroll.contentY);
        }
    }

    // gnome seeds the bookmarks file with the home folders; those already have rows
    readonly property var bookmarks: {
        var have = ({});
        have[side.app.home] = true;
        for (var i = 0; i < side.app.places.length; i++) have[side.app.places[i].path] = true
        return side.app.bookmarks.filter(function(b) {
            return !have[b.path];
        });
    }

    // rows under a heading, at the height the order gives them
    component Section: Item {
        id: part

        default property alias rows: partRows.data
        property string key: ""
        readonly property int at: side.sectionOrder.indexOf(part.key)
        readonly property bool held: part.at >= 0 && side.dragIn === "sections" && side.dragFrom === part.at
        property real shift: side.shiftOf("sections", part.at)
        readonly property real offset: part.held ? side.dragBy : part.shift

        y: part.at < 0 ? 0 : side.sectionTop(part.key)
        z: part.held ? 5 : 0
        width: scroll.width
        height: part.visible ? partRows.implicitHeight : 0

        Behavior on shift {
            enabled: side.making

            NumberAnimation {
                duration: Theme.ms(180)
                easing.type: Easing.OutCubic
            }

        }

        // in the hand it lies over the others
        Rectangle {
            visible: part.held
            anchors.fill: parent
            anchors.leftMargin: Theme.dp(6)
            anchors.rightMargin: Theme.dp(6)
            anchors.topMargin: Theme.dp(8)
            radius: 8
            color: Theme.surfaceHigh
            border.width: 1
            border.color: Theme.alpha(Theme.accent, 0.5)
        }

        Column {
            id: partRows

            readonly property Item sect: part

            width: parent.width
        }

        transform: Translate {
            y: part.offset
        }

    }

    component Heading: LText {
        id: heading

        property string section: ""

        width: parent ? parent.width : 0
        leftPadding: Theme.dp(22)
        topPadding: Theme.dp(16)
        bottomPadding: Theme.dp(4)
        role: "labelLarge"
        color: Theme.subtext

        MouseArea {
            id: headArea

            anchors.fill: parent
            cursorShape: pressed && side.dragIn !== "" ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            onPressed: (mouse) => {
                return side.press(headArea, mouse);
            }
            onPositionChanged: (mouse) => {
                return side.pull(headArea, mouse, "sections", side.sectionOrder.indexOf(heading.section));
            }
            onReleased: side.release(false)
            onCanceled: side.release(true)
        }

    }

    component Place: Item {
        id: place

        // the section it can be dragged in, and which row of it this is
        property string section: ""
        property int at: -1
        readonly property bool held: place.at >= 0 && side.dragIn === place.section && side.dragFrom === place.at
        property real shift: side.shiftOf(place.section, place.at)
        readonly property Item part: place.parent && place.parent.sect ? place.parent.sect : null
        // where it is in the whole list, and how far a drag has it from there
        readonly property real upper: place.y + (place.part ? place.part.y : 0)
        readonly property real offset: (place.held ? side.dragBy : place.shift) + (place.part ? place.part.offset : 0)
        property string label: ""
        property string slot: "folder"
        property string target: ""
        property string trailing: ""
        property real usage: -1
        // a drive's room left, as words
        property string free: ""
        property bool ejectable: false
        property bool drop: true
        property bool missing: false
        // a colour a bookmark was given, or none
        property string tint: ""
        // the material symbol for a row the icon theme has no glyph for
        property string icon: "folder"
        property string ejectTip: "Eject"
        readonly property bool on: place.target !== "" && side.here === place.target
        property bool hovering: false

        // a drop landing: a wave from where it fell, what fell flying into the
        // glyph, the glyph taking it (a squash and spring; the trash wobbles) and
        // +n rising off it
        property real bounce: 1
        property real wobble: 0
        property real pulse: 0
        property int landed: 0
        property url landedImage
        readonly property bool isTrash: place.target.indexOf("trash:") === 0
        // the glyph's own swell under the pointer or a drag, eased apart from the bounce
        property real swell: rowArea.pressed ? 0.92 : (rowArea.containsMouse || place.hovering) ? 1.12 : 1

        function receive(x, y, n) {
            if (Theme.motionScale <= 0)
                return ;

            place.landed = n;
            place.landedImage = side.app.dragImage;
            waveLoader.cx = x;
            waveLoader.cy = y;
            waveLoader.restart();
            flyer.fromX = x - flyer.width / 2;
            flyer.fromY = y - flyer.height / 2;
            take.restart();
        }

        signal eject()
        signal menu(real x, real y)
        // a click on a row with nowhere to go, like a drive not mounted yet
        signal picked()

        width: parent ? parent.width : 0
        height: side.rowH
        z: place.held ? 5 : 0
        opacity: place.missing ? 0.5 : 1
        // how much of the row the pill covers right now: its words and glyph
        // light as the pill arrives, not before
        readonly property real lit: {
            var top = Math.max(place.upper, glider.upper), bottom = Math.min(place.upper + place.height, glider.lower);
            return Math.max(0, Math.min(1, (bottom - top) / Math.max(1, place.height))) * glider.opacity;
        }
        readonly property color ink: Qt.tint(Theme.text, Qt.rgba(Theme.fgAccentContainer.r, Theme.fgAccentContainer.g, Theme.fgAccentContainer.b, place.lit))
        readonly property color softInk: Qt.tint(Theme.subtext, Qt.rgba(Theme.fgAccentContainer.r, Theme.fgAccentContainer.g, Theme.fgAccentContainer.b, place.lit))

        onOnChanged: {
            if (place.on)
                side.activeRow = place;
            else if (side.activeRow === place)
                Qt.callLater(side.letGo, place);
        }
        Component.onCompleted: {
            if (place.on)
                side.activeRow = place;

        }
        Component.onDestruction: {
            if (side.activeRow === place)
                side.activeRow = null;

            // a drive pulled out in mid-drag: nothing will let go of it
            if (place.held) {
                settle.stop();
                side.dragTo = side.dragFrom;
                side.commit();
            }
        }

        transform: Translate {
            y: place.held ? side.dragBy : place.shift
        }

        Behavior on shift {
            enabled: side.making

            NumberAnimation {
                duration: Theme.ms(180)
                easing.type: Easing.OutCubic
            }

        }

        Behavior on swell {
            NumberAnimation {
                duration: Theme.durDefaultSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.curveDefaultSpatial
            }

        }

        // what fell travels into the glyph and is gone, then the glyph takes it
        SequentialAnimation {
            id: take

            PropertyAction {
                target: flyer
                property: "t"
                value: 0
            }

            NumberAnimation {
                target: flyer
                property: "t"
                to: 1
                duration: Theme.ms(320)
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.easeEmphasizedAccel
            }

            ScriptAction {
                script: {
                    if (place.isTrash)
                        shake.restart();
                    else
                        squash.restart();
                    rise.restart();
                }
            }

        }

        // either way it ends the same: the glyph flashes the accent and +n floats up
        ParallelAnimation {
            id: rise

            NumberAnimation {
                target: place
                property: "pulse"
                from: 1
                to: 0
                duration: Theme.ms(620)
                easing.type: Easing.OutQuad
            }

            NumberAnimation {
                target: countUp
                property: "t"
                from: 0
                to: 1
                duration: Theme.ms(900)
                easing.type: Easing.OutCubic
            }

        }

        ParallelAnimation {
            id: squash

            SequentialAnimation {
                NumberAnimation {
                    target: place
                    property: "bounce"
                    to: 0.74
                    duration: Theme.ms(80)
                    easing.type: Easing.OutQuad
                }

                NumberAnimation {
                    target: place
                    property: "bounce"
                    to: 1.24
                    duration: Theme.ms(130)
                    easing.type: Easing.OutQuad
                }

                NumberAnimation {
                    target: place
                    property: "bounce"
                    to: 1
                    duration: Theme.ms(380)
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.curveFastSpatial
                }

            }

        }

        ParallelAnimation {
            id: shake

            SequentialAnimation {
                NumberAnimation {
                    target: place
                    property: "wobble"
                    to: -13
                    duration: Theme.ms(70)
                }

                NumberAnimation {
                    target: place
                    property: "wobble"
                    to: 10
                    duration: Theme.ms(110)
                }

                NumberAnimation {
                    target: place
                    property: "wobble"
                    to: -6
                    duration: Theme.ms(110)
                }

                NumberAnimation {
                    target: place
                    property: "wobble"
                    to: 3
                    duration: Theme.ms(100)
                }

                NumberAnimation {
                    target: place
                    property: "wobble"
                    to: 0
                    duration: Theme.ms(140)
                    easing.type: Easing.OutQuad
                }

            }

        }

        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: Theme.dp(6)
            anchors.rightMargin: Theme.dp(6)
            radius: 6
            // the pill under the row you are in is the glider's; this lights for drops
            // in the hand the row lies over the others, so it is solid
            color: place.held ? (place.on ? Theme.accentContainer : Theme.surfaceHigh) : place.hovering ? Theme.alpha(Theme.accent, 0.22) : "transparent"
            border.width: place.held ? 1 : 0
            border.color: Theme.alpha(Theme.accent, 0.5)

            // the row's own pointer: hover tint, the ripple, and the clicks
            StateLayer {
                id: rowArea

                anchors.fill: parent
                anchors.rightMargin: place.ejectable ? Theme.dp(40) : 0
                radius: parent.radius
                tint: place.on ? Theme.fgAccentContainer : Theme.text
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                cursorShape: place.held ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                onPressed: (mouse) => {
                    return side.press(rowArea, mouse);
                }
                onPositionChanged: (mouse) => {
                    return side.pull(rowArea, mouse, place.section, place.at);
                }
                onReleased: side.release(false)
                onCanceled: side.release(true)
                onClicked: (mouse) => {
                    if (side.dragged)
                        return ;

                    if (mouse.button === Qt.RightButton) {
                        var p = rowArea.mapToItem(side.win.contentRoot, mouse.x, mouse.y);
                        place.menu(p.x, p.y);
                    } else if (place.target !== "") {
                        if (mouse.button === Qt.MiddleButton || (mouse.modifiers & Qt.ControlModifier))
                            side.win.newTab(place.target);
                        else
                            side.win.go(place.target);
                    } else if (mouse.button === Qt.LeftButton) {
                        place.picked();
                    }
                }
            }

            // the wave a drop sends across the pill from where it fell
            Loader {
                id: waveLoader

                property real cx: 0
                property real cy: 0

                function restart() {
                    waveLoader.active = false;
                    waveLoader.active = true;
                }

                anchors.fill: parent
                active: false

                sourceComponent: ClippingRectangle {
                    color: "transparent"
                    radius: 6

                    Rectangle {
                        id: dropWave

                        readonly property real reach: Math.sqrt(waveLoader.width * waveLoader.width + waveLoader.height * waveLoader.height)
                        property real grow: 0.05
                        property real fade: 1

                        x: waveLoader.cx - width / 2
                        y: waveLoader.cy - height / 2
                        width: dropWave.reach * 2 * dropWave.grow
                        height: width
                        radius: width / 2
                        color: Theme.accent
                        opacity: 0.3 * dropWave.fade

                        ParallelAnimation {
                            running: true
                            onFinished: waveLoader.active = false

                            NumberAnimation {
                                target: dropWave
                                property: "grow"
                                to: 1
                                duration: Theme.ms(520)
                                easing.type: Easing.OutCubic
                            }

                            SequentialAnimation {
                                PauseAnimation {
                                    duration: Theme.ms(200)
                                }

                                NumberAnimation {
                                    target: dropWave
                                    property: "fade"
                                    to: 0
                                    duration: Theme.ms(380)
                                }

                            }

                        }

                    }

                }

            }

            // the place's glyph, swelling under the pointer or a drop
            PlaceGlyph {
                id: rowIcon

                anchors.left: parent.left
                anchors.leftMargin: Theme.dp(14)
                anchors.verticalCenter: parent.verticalCenter
                size: Theme.dp(22)
                slot: place.slot
                fallback: place.icon
                color: Qt.tint(place.tint !== "" ? side.app.ink(place.tint) : place.softInk, Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, place.pulse))
                animateColor: false
                scale: place.swell * place.bounce
                rotation: place.wobble

            }

            LText {
                anchors.left: parent.left
                anchors.leftMargin: Theme.dp(50)
                anchors.right: freeText.visible ? freeText.left : tail.left
                anchors.rightMargin: Theme.dp(6)
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: place.usage >= 0 ? -Theme.dp(5) : 0
                role: "titleSmall"
                text: place.label
                color: place.ink
                elide: Text.ElideRight
            }

            LText {
                id: freeText

                // the name comes first: a narrow sidebar leaves the room left to the line below it
                visible: place.free !== "" && place.width >= Theme.dp(230)
                anchors.right: tail.left
                anchors.rightMargin: Theme.dp(10)
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -Theme.dp(5)
                role: "labelSmall"
                text: place.free
                color: place.softInk
            }

            // what fell, on its way into the glyph: its own picture when it came
            // from aequalyn-fm, a page otherwise
            Item {
                id: flyer

                property real fromX: 0
                property real fromY: 0
                property real t: 1
                readonly property real toX: rowIcon.x + rowIcon.width / 2 - width / 2
                readonly property real toY: rowIcon.y + rowIcon.height / 2 - height / 2

                z: 3
                width: Theme.dp(30)
                height: Theme.dp(30)
                // a little arc on the way, as a thing tossed rather than slid
                x: flyer.fromX + (flyer.toX - flyer.fromX) * flyer.t
                y: flyer.fromY + (flyer.toY - flyer.fromY) * flyer.t - Math.sin(Math.PI * flyer.t) * Theme.dp(10)
                scale: 1 - 0.72 * flyer.t
                opacity: 1 - Math.pow(flyer.t, 4)
                visible: flyer.t < 1

                Image {
                    anchors.fill: parent
                    visible: place.landedImage.toString() !== ""
                    source: place.landedImage
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                }

                Rectangle {
                    anchors.fill: parent
                    visible: place.landedImage.toString() === ""
                    radius: Theme.dp(6)
                    color: Theme.secondaryContainer

                    Icon {
                        anchors.centerIn: parent
                        name: "draft"
                        size: Theme.dp(18)
                        fill: 1
                        color: Theme.fgSecondaryContainer
                    }

                }

            }

            // +n, rising off the glyph
            LText {
                id: countUp

                property real t: 0

                z: 3
                x: rowIcon.x + rowIcon.width - Theme.dp(4)
                y: rowIcon.y - Theme.dp(6) - countUp.t * Theme.dp(14)
                role: "labelLarge"
                text: "+" + place.landed
                color: Theme.accent
                opacity: countUp.t <= 0 || countUp.t >= 1 ? 0 : (countUp.t < 0.15 ? countUp.t / 0.15 : (1 - countUp.t) / 0.85)
                visible: opacity > 0
            }

            // how full a drive is
            Rectangle {
                visible: place.usage >= 0
                anchors.left: parent.left
                anchors.leftMargin: Theme.dp(50)
                anchors.right: tail.left
                anchors.rightMargin: Theme.dp(10)
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: Theme.dp(11)
                height: Theme.dp(4)
                radius: 6
                color: Theme.alpha(place.ink, 0.14)

                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, place.usage))
                    height: parent.height
                    radius: 6
                    color: place.usage > 0.9 ? Theme.error : Qt.tint(Theme.accent, Qt.rgba(Theme.fgAccentContainer.r, Theme.fgAccentContainer.g, Theme.fgAccentContainer.b, place.lit))

                    Behavior on width {
                        NumberAnimation {
                            duration: Theme.durDefaultSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.curveDefaultSpatial
                        }

                    }

                }

            }

            Item {
                id: tail

                anchors.right: parent.right
                anchors.rightMargin: Theme.dp(6)
                anchors.verticalCenter: parent.verticalCenter
                width: place.ejectable ? Theme.dp(30) : count.implicitWidth + Theme.dp(6)
                height: Theme.dp(30)

                LText {
                    id: count

                    anchors.centerIn: parent
                    visible: !place.ejectable && place.trailing !== ""
                    role: "labelMedium"
                    text: place.trailing
                    color: place.softInk
                }

                IconButton {
                    anchors.centerIn: parent
                    visible: place.ejectable
                    size: "xs"
                    icon: "eject"
                    tooltip: place.ejectTip
                    onClicked: place.eject()

                    Tip {
                    }

                }

            }

            DropArea {
                anchors.fill: parent
                enabled: place.drop && place.target !== ""
                keys: ["text/uri-list"]
                onEntered: place.hovering = true
                onExited: place.hovering = false
                onDropped: (drop) => {
                    place.hovering = false;
                    if (place.target.indexOf("trash:") === 0) {
                        var uris = [];
                        for (var k = 0; k < drop.urls.length; k++) uris.push(drop.urls[k].toString())
                        drop.acceptProposedAction();
                        side.win.trashUris(uris);
                    } else {
                        side.win.pane.dropInto(place.target, drop);
                    }
                    if (drop.accepted)
                        place.receive(drop.x, drop.y, drop.urls.length);

                }
            }

        }

    }

    // at its own width always, sliding out to the left as the sidebar closes
    Flickable {
        id: scroll

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        x: Math.min(0, side.width - side.fullW)
        width: side.fullW
        opacity: Math.max(0, Math.min(1, side.width / side.fullW * 1.3 - 0.3))
        contentHeight: list.implicitHeight + Theme.dp(12)
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        // flickable's own wheel crawls: on wayland it takes a notch's 15 pixels.
        // four rows a notch; a touchpad (the one with phases) at the folder view's pace
        WheelHandler {
            target: null
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: (event) => {
                var maxY = Math.max(0, scroll.contentHeight - scroll.height);
                if (event.phase !== Qt.NoScrollPhase) {
                    sideGlide.stop();
                    scroll.contentY = Math.max(0, Math.min(maxY, scroll.contentY - event.pixelDelta.y * 2.4));
                    return ;
                }
                sideGlide.to = Math.max(0, Math.min(maxY, (sideGlide.running ? sideGlide.to : scroll.contentY) - event.angleDelta.y / 120 * side.rowH * 4));
                sideGlide.restart();
            }
        }

        NumberAnimation {
            id: sideGlide

            target: scroll
            property: "contentY"
            duration: Theme.durShort
            easing.type: Easing.OutCubic
        }

        // the pill for the row you are in. going to another row it stretches: the
        // edge on the way leads, the other follows and closes up behind it, with
        // nothing overshooting the row. from no row at all it appears in place
        Rectangle {
            id: glider

            // its edges: Item's own top and bottom are anchor lines, final, so not these
            property real upper: 0
            property real lower: 0
            // it has been somewhere since it last faded, so the next row is a glide
            property bool settled: false

            // glide: to another row; otherwise the row itself moved (a list above it
            // changed), and both edges go together
            function follow(glide) {
                var r = side.activeRow;
                if (!r) {
                    glider.settled = false;
                    return ;
                }
                var t = r.upper, b = r.upper + r.height;
                if (!glider.settled || Theme.motionScale <= 0) {
                    edges.stop();
                    glider.upper = t;
                    glider.lower = b;
                    glider.settled = true;
                    return ;
                }
                if (Math.abs(t - glider.upper) < 0.5 && Math.abs(b - glider.lower) < 0.5)
                    return ;

                var down = t > glider.upper;
                var lead = glide ? Theme.ms(200) : Theme.ms(260);
                var trail = glide ? Theme.ms(330) : Theme.ms(260);
                topAnim.to = t;
                bottomAnim.to = b;
                topAnim.duration = down ? trail : lead;
                bottomAnim.duration = down ? lead : trail;
                topAnim.easing.bezierCurve = down ? Theme.curveStandard : Theme.easeEmphasizedDecel;
                bottomAnim.easing.bezierCurve = down ? Theme.easeEmphasizedDecel : Theme.curveStandard;
                edges.restart();
            }

            x: Theme.dp(6)
            y: glider.upper
            width: list.width - Theme.dp(16)
            height: Math.max(0, glider.lower - glider.upper)
            radius: 6
            color: Theme.accentContainer
            opacity: side.activeRow ? 1 : 0
            scale: side.activeRow ? 1 : 0.94
            visible: opacity > 0

            // it goes along with a row being dragged, or making room
            transform: Translate {
                y: side.activeRow ? side.activeRow.offset : 0
            }

            ParallelAnimation {
                id: edges

                NumberAnimation {
                    id: topAnim

                    target: glider
                    property: "upper"
                    easing.type: Easing.BezierSpline
                }

                NumberAnimation {
                    id: bottomAnim

                    target: glider
                    property: "lower"
                    easing.type: Easing.BezierSpline
                }

            }

            Connections {
                function onActiveRowChanged() {
                    glider.follow(true);
                }

                target: side
            }

            // the row moves when the lists above it change
            Connections {
                function onUpperChanged() {
                    glider.follow(false);
                }

                target: side.activeRow
                ignoreUnknownSignals: true
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Theme.durShort
                }

            }

            Behavior on scale {
                NumberAnimation {
                    duration: Theme.durShort
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.curveStandard
                }

            }

        }

        Item {
            id: list

            width: scroll.width
            height: list.implicitHeight
            implicitHeight: topPart.y + topPart.height + foldersPart.height + bookmarksPart.height + devicesPart.height + networkPart.height

            Section {
                id: topPart

                y: Theme.dp(6)

                Repeater {
                    model: side.tops.length

                    delegate: Place {
                        required property int index
                        readonly property string which: side.tops[index] || ""

                        section: "top"
                        at: index
                        label: Tr.maybe(which === "home" ? "Home" : which === "recent" ? "Recent" : "Trash")
                        slot: which === "home" ? "folder-home" : which === "recent" ? "recent" : side.app.trashCount > 0 ? "trash-full" : "trash"
                        target: which === "home" ? side.app.home : which === "recent" ? "recent:///" : "trash:///"
                        drop: which !== "recent"
                        trailing: which === "trash" && side.app.trashCount > 0 ? String(side.app.trashCount) : ""
                        onMenu: (x, y) => {
                            if (which === "trash")
                                side.win.trashMenu(x, y);

                        }
                    }

                }

            }

            Section {
                id: foldersPart

                key: "folders"
                visible: side.app.places.length > 0

                Heading {
                    section: "folders"
                    text: Tr.maybe("Folders")
                }

                Repeater {
                    model: side.folders.length

                    delegate: Place {
                        required property int index
                        readonly property var modelData: side.folders[index] || ({})

                        section: "folders"
                        at: index
                        label: modelData.label || ""
                        slot: modelData.slot || "folder"
                        target: modelData.path || ""
                    }

                }

            }

            Section {
                id: bookmarksPart

                key: "bookmarks"

                Heading {
                    section: "bookmarks"
                    text: Tr.maybe("Bookmarks")
                }

                // none yet: how to make one
                LText {
                    visible: side.bookmarks.length === 0
                    width: parent.width
                    leftPadding: Theme.dp(22)
                    rightPadding: Theme.dp(16)
                    topPadding: Theme.dp(2)
                    bottomPadding: Theme.dp(6)
                    role: "bodySmall"
                    wrapMode: Text.WordWrap
                    text: Tr.maybe("Ctrl+D keeps the folder you're in here")
                    color: Theme.subtext
                }

                Repeater {
                    model: side.bookmarks.length

                    delegate: Place {
                        required property int index
                        readonly property var modelData: side.bookmarks[index] || ({})

                        section: "bookmarks"
                        at: index
                        label: modelData.label || ""
                        // a folder on another machine draws as one
                        slot: modelData.remote || !modelData.path ? "folder-remote" : "folder"
                        target: modelData.path || modelData.uri || ""
                        tint: side.app.bookmarkColour(modelData.uri || "")
                        missing: modelData.path !== undefined && modelData.path !== "" && !modelData.exists
                        onMenu: (x, y) => {
                            return side.win.bookmarkMenu(modelData, x, y);
                        }
                    }

                }

            }

            Section {
                id: devicesPart

                key: "devices"

                Heading {
                    section: "devices"
                    text: Tr.maybe("Devices")
                }

                // the system's own drive first, then other disks, then what's plugged in
                Repeater {
                    model: side.devices.length

                    delegate: Place {
                        required property int index
                        readonly property var modelData: side.devices[index] || ({})
                        readonly property var space: side.app.volumeSpace[modelData.id] || null

                        section: "devices"
                        at: index
                        label: modelData.label || ""
                        slot: modelData.slot || "drive"
                        target: modelData.mounted ? (modelData.path || modelData.uri || "") : ""
                        usage: space && space.total > 0 ? 1 - space.free / space.total : -1
                        free: space && space.total > 0 ? side.app.sizeText(space.free) + " free" : ""
                        ejectable: modelData.mounted === true && (modelData.canEject || modelData.canUnmount)
                        onEject: side.win.unmount(modelData)
                        onMenu: (x, y) => {
                            return side.win.driveMenu(modelData, x, y);
                        }
                        // a drive not mounted yet mounts on a click
                        onPicked: {
                            if (!modelData.mounted)
                                side.win.mount(modelData);

                        }
                    }

                }

            }

            Section {
                id: networkPart

                key: "network"

                Heading {
                    section: "network"
                    text: Tr.maybe("Network")
                }

                // shares connected to, then the computers nearby, then a new one
                Repeater {
                    model: side.shares.length

                    delegate: Place {
                        required property int index
                        readonly property var modelData: side.shares[index] || ({})
                        readonly property var space: side.app.volumeSpace[modelData.id] || null

                        section: "network"
                        at: index
                        label: modelData.label || ""
                        slot: modelData.slot || "network"
                        target: modelData.path || modelData.uri || ""
                        usage: space && space.total > 0 ? 1 - space.free / space.total : -1
                        free: space && space.total > 0 ? side.app.sizeText(space.free) + " free" : ""
                        ejectable: modelData.canUnmount === true || modelData.canEject === true
                        ejectTip: "Disconnect"
                        onEject: side.win.unmount(modelData)
                        onMenu: (x, y) => {
                            return side.win.driveMenu(modelData, x, y);
                        }
                    }

                }

                // hidden, it must not hold the pill: an unseen row still sits under it
                Place {
                    visible: side.app.canDiscover
                    label: Tr.maybe("Nearby")
                    slot: "network"
                    target: side.app.canDiscover ? "network:///" : ""
                    drop: false
                }

                Place {
                    label: Tr.maybe("Connect to server")
                    slot: "connect"
                    icon: "add_link"
                    drop: false
                    onPicked: side.win.connectServer("")
                }

            }

            // a folder dropped on the heading, or on the words under it, is bookmarked
            DropArea {
                x: bookmarksPart.x
                y: bookmarksPart.y
                width: bookmarksPart.width
                height: bookmarksPart.height - side.bookmarks.length * side.rowH
                keys: ["text/uri-list"]
                onDropped: (drop) => {
                    var uris = [];
                    for (var k = 0; k < drop.urls.length; k++) uris.push(drop.urls[k].toString())
                    // it stays where it is, whatever the app it came from had in mind
                    drop.accept(Qt.CopyAction);
                    side.win.bookmarkUris(uris);
                }

                Rectangle {
                    anchors.fill: parent
                    anchors.topMargin: Theme.dp(8)
                    anchors.leftMargin: Theme.dp(6)
                    anchors.rightMargin: Theme.dp(6)
                    radius: 6
                    visible: parent.containsDrag
                    color: Theme.alpha(Theme.accent, 0.22)
                }

            }

        }

    }

}
