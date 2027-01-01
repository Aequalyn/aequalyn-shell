// What a dock's folder holds, beside the dock and painted as the dock is: click an app to open
// it, the pencil (or a right click) to take apps out and give the folder a name, + to add one.
import QtQuick
import Quickshell
import  "../../style/Style.js" as Style
import  "../../style/Paint.js" as Paint
import "root:/settings"
import "root:/i18n"

PopupWindow {
  id: pop
  required property var win          // the dock's window
  property string folder: ""         // its id; "" while closed
  readonly property var held: win.cfg.folders && win.cfg.folders[folder] ? win.cfg.folders[folder] : null
  // kept while it closes, so it doesn't shrink on its way out
  property var shown: ({ name: "", apps: [] })
  onHeldChanged: if (held) shown = held
  property bool editing: false
  onFolderChanged: { editing = false; if (folder !== "") name.clear(); }
  function edit() {
    editing = true;
    name.text = shown.name; name.cursorPosition = name.text.length;
    name.forceActiveFocus();
  }
  function keepName() { if (held && name.text.trim() !== held.name) win.svc.renameFolder(win.idx, folder, name.text); }
  function done() { keepName(); editing = false; }

  grabFocus: true
  visible: folder !== "" && held !== null
  // a moment later: what closed it may be the folder itself going away
  onVisibleChanged: if (!visible) Qt.callLater(() => { if (pop.visible) return; if (pop.editing) pop.done(); pop.win.openFolder = ""; })

  // the dock's own look; its ends are made for a thin bar, so on something this tall they are
  // rounded, and words need something behind them
  readonly property var look: Object.assign({}, win.cfg, {
    ends: win.cfg.ends === "square" ? "square" : "rounded", ornaments: "none",
    radius: win.cfg.ends === "rounded" ? Math.min(28, win.cfg.radius) : 22,
    surface: win.cfg.surface === "clear" ? "frost" : win.cfg.surface, opacity: Math.max(75, win.cfg.opacity)
  })
  readonly property int glow: Style.marginFor(look)
  readonly property int icon: Math.max(28, Math.min(56, win.cfg.size))
  readonly property int cellW: icon + 40
  readonly property int cellH: icon + 34
  readonly property int count: shown.apps.length + 1
  readonly property int cols: count <= 5 ? Math.max(3, count) : Math.min(6, Math.max(4, Math.ceil(Math.sqrt(count))))
  implicitWidth: cols * cellW + 28 + glow * 2
  implicitHeight: 44 + Math.ceil(count / cols) * cellH + 14 + glow * 2
  color: "transparent"

  Canvas {
    id: body
    anchors.fill: parent
    readonly property string key: JSON.stringify([Style.styleOf(pop.look), pop.look.opacity, pop.look.radius, pop.win.pal, width, height, AequalynSettings.softened])
    onKeyChanged: requestPaint()
    onVisibleChanged: if (visible) requestPaint()
    onPaint: Paint.paint(getContext("2d"), Style.params(pop.look, pop.win.pal, width, height, pop.glow, { edge: "bottom", blurEnabled: AequalynSettings.softened }))
  }

  Item {
    anchors { fill: parent; margins: pop.glow + 14; topMargin: pop.glow + 8 }
    focus: true
    Keys.onEscapePressed: pop.editing ? pop.editing = false : pop.win.openFolder = ""
    Keys.onReturnPressed: pop.editing ? pop.done() : pop.edit()

    Item {
      id: head
      width: parent.width; height: 32
      Text {
        anchors { left: parent.left; leftMargin: 6; right: pencil.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        visible: !pop.editing
        textFormat: Text.PlainText
        text: pop.shown.name !== "" ? pop.shown.name : Tr.t("Folder")
        color: pop.win.pal.fg
        elide: Text.ElideRight
        font.pixelSize: 13; font.bold: true; font.family: pop.win.uiFont
        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: pop.edit() }
      }
      Rectangle {
        anchors { left: parent.left; right: pencil.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        visible: pop.editing
        height: 28; radius: 8
        color: Qt.alpha(pop.win.pal.fg, 0.1)
        border.width: 1; border.color: Qt.alpha(pop.win.pal.ac, 0.8)
        SearchField {
          id: name
          anchors { fill: parent; leftMargin: 9; rightMargin: 9 }
          maxChars: 32
          color: pop.win.pal.fg
          selectionColor: Qt.alpha(pop.win.pal.ac, 0.4)
          fontPixelSize: 13
          fontFamily: pop.win.uiFont
        }
        Text {
          anchors { left: parent.left; leftMargin: 9; verticalCenter: parent.verticalCenter }
          visible: name.text === "" && !name.activeFocus
          text: Tr.t("Name this folder")
          color: Qt.alpha(pop.win.pal.fg, 0.5)
          font.pixelSize: 13; font.family: pop.win.uiFont
        }
      }
      Rectangle {
        id: pencil
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: 28; height: 28; radius: 8
        color: Qt.alpha(pop.win.pal.fg, pencilArea.containsMouse || pop.editing ? 0.14 : 0)
        Text {
          anchors.centerIn: parent
          text: pop.editing ? "\u{F012C}" : "\u{F03EB}"
          color: pop.editing ? pop.win.pal.ac : pop.win.pal.fg
          font.pixelSize: 15; font.family: AequalynSettings.monoFont
        }
        MouseArea { id: pencilArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pop.editing ? pop.done() : pop.edit() }
      }
    }

    Grid {
      anchors { top: head.bottom; topMargin: 4 }
      columns: pop.cols
      Repeater {
        model: pop.shown.apps
        delegate: Item {
          id: one
          required property string modelData
          readonly property var entry: { AppEntries.rev; return AppEntries.byId(modelData); }
          readonly property var wins: pop.win.windowsOf(entry)
          width: pop.cellW; height: pop.cellH
          Rectangle { anchors { fill: parent; margins: 2 } radius: 12; color: Qt.alpha(pop.win.pal.fg, area.containsMouse ? 0.14 : 0) }
          AppIcon { id: pic; anchors.horizontalCenter: parent.horizontalCenter; y: 7; size: pop.icon; entry: one.entry; wins: one.wins }
          Text {
            visible: pic.missing
            anchors.centerIn: pic
            text: one.modelData.charAt(0).toUpperCase()
            color: pop.win.pal.fg; font.bold: true; font.pixelSize: pop.icon * 0.5
          }
          Text {
            anchors { left: parent.left; right: parent.right; margins: 6; top: pic.bottom; topMargin: 4 }
            horizontalAlignment: Text.AlignHCenter
            textFormat: Text.PlainText
            text: one.entry ? one.entry.name : one.modelData
            color: pop.win.pal.fg
            elide: Text.ElideRight
            font.pixelSize: 11; font.family: pop.win.uiFont
          }
          Rectangle {
            visible: one.wins.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - 7
            width: 5; height: 5; radius: 2.5
            color: one.wins.some(t => pop.win.isUrgent(t)) ? pop.win.pal.hot : pop.win.pal.ac
          }
          MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: m => {
              if (m.button === Qt.RightButton) { pop.edit(); return; }
              if (pop.editing) return;
              const e = one.entry, ws = one.wins, w = pop.win;
              w.openFolder = "";
              w.activate(e, ws);
            }
          }
          // out of the folder, back onto the dock
          Rectangle {
            visible: pop.editing
            x: pic.x + pic.width - 9; y: 0
            width: 20; height: 20; radius: 10
            color: outArea.containsMouse ? pop.win.pal.hot : pop.win.pal.fg
            Text { anchors.centerIn: parent; text: "\u{F0374}"; color: pop.win.pal.bg; font.pixelSize: 13; font.family: AequalynSettings.monoFont }
            MouseArea {
              id: outArea
              anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
              onClicked: { pop.keepName(); pop.win.svc.takeOut(pop.win.idx, pop.folder, one.modelData); }
            }
          }
        }
      }
      Item {
        width: pop.cellW; height: pop.cellH
        Rectangle {
          anchors.horizontalCenter: parent.horizontalCenter; y: 7
          width: pop.icon; height: pop.icon; radius: width * 0.28
          color: Qt.alpha(pop.win.pal.fg, plusArea.containsMouse ? 0.2 : 0.08)
          Text { anchors.centerIn: parent; text: "+"; color: pop.win.pal.fg; font.pixelSize: parent.width * 0.5 }
        }
        Text {
          anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: pop.icon + 11 }
          text: Tr.t("Add"); color: Qt.alpha(pop.win.pal.fg, 0.7); font.pixelSize: 11; font.family: pop.win.uiFont
        }
        MouseArea {
          id: plusArea
          anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
          onClicked: { const w = pop.win, id = pop.folder; if (pop.editing) pop.done(); w.openFolder = ""; w.addInto = id; w.addOpen = true; }
        }
      }
    }
  }
}
