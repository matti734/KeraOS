import QtQuick
import QtQuick.Window
// Screenshot: the screen freezes, you drag over a part of it or take it whole.
GlassWindow { id: w; property var shell; readonly property bool open: shell.shotOpen; property bool sel: false
    width: Screen.width; height: Screen.height
    Component.onCompleted: { Surface.layer(w, "kera-shot", 3, 15, -1, 1); if (open) begin() }
    onOpenChanged: if (open) begin()
    function begin() { sel = false; pic.source = "image://shot/" + Shot.rev; box.width = box.height = 0; visible = true; root.forceActiveFocus(); flash.stop() }
    function close() { w.visible = false; pic.source = ""; Shot.drop(); w.shell.shotOpen = false }
    function keep(x, y, ww, hh) { const f = Shot.save(Qt.rect(x / width, y / height, ww / width, hh / height)); flash.start()
        Sys.detach(["/usr/lib/keraos/shot-toast", f]) }
    Item { id: root; anchors.fill: parent; focus: true
        Keys.onEscapePressed: w.close(); Keys.onReturnPressed: w.keep(0, 0, w.width, w.height)
        Image { id: pic; anchors.fill: parent; cache: false; smooth: false }
        // everything outside the selection is dimmed
        readonly property color shade: "#73000000"
        Rectangle { color: root.shade; width: parent.width; height: box.height > 0 ? box.y : parent.height }
        Rectangle { visible: box.height > 0; color: root.shade; y: box.y + box.height; width: parent.width; height: parent.height - y }
        Rectangle { visible: box.height > 0; color: root.shade; y: box.y; width: box.x; height: box.height }
        Rectangle { visible: box.height > 0; color: root.shade; y: box.y; x: box.x + box.width; width: parent.width - x; height: box.height }
        MouseArea { id: ma; anchors.fill: parent; cursorShape: Qt.CrossCursor; property real sx; property real sy
            onPressed: e => { sx = e.x; sy = e.y; box.x = sx; box.y = sy; box.width = box.height = 0 }
            onPositionChanged: e => { box.x = Math.max(0, Math.min(sx, e.x)); box.y = Math.max(0, Math.min(sy, e.y)); box.width = Math.min(w.width, Math.max(sx, e.x)) - box.x; box.height = Math.min(w.height, Math.max(sy, e.y)) - box.y }
            onReleased: { if (box.width > 8 && box.height > 8) w.keep(box.x, box.y, box.width, box.height); else box.width = box.height = 0 } }
        Rectangle { id: box; visible: width > 0; color: "transparent"; border.width: 2; border.color: Theme.vivid
            Rectangle { y: parent.height + 10 > w.height - 40 ? parent.height - 42 : parent.height + 8; x: 6; width: sz.width + 20; height: 30; radius: 15; color: "#cc1c1511"; Txt { id: sz; anchors.centerIn: parent; text: Math.round(box.width * Screen.devicePixelRatio) + " × " + Math.round(box.height * Screen.devicePixelRatio); color: "white"; font.pixelSize: 13 } } }
        Rectangle { visible: !ma.pressed; anchors.horizontalCenter: parent.horizontalCenter; y: parent.height - 96; width: tb.width + 24; height: 60; radius: 30; color: Theme.container; border.color: Theme.glassEdge
            Row { id: tb; anchors.centerIn: parent; spacing: 8; Txt { height: 42; leftPadding: 12; rightPadding: 8; text: "Drag over what you want to keep"; font.weight: Font.Medium } Btn { text: "Whole screen"; onClicked: w.keep(0, 0, w.width, w.height) } Btn { kind: "tonal"; text: "Cancel"; onClicked: w.close() } } }
        Rectangle { id: white; anchors.fill: parent; color: "white"; opacity: 0; visible: opacity > 0 }
        SequentialAnimation { id: flash; NumberAnimation { target: white; property: "opacity"; from: 0.7; to: 0; duration: 220 } ScriptAction { script: w.close() } } } }
