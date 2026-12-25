import QtQuick
import QtQuick.Window
// Window layouts: opens next to the maximise button when the pointer rests on it, or with Super + Z.
GlassWindow { id: w; property var shell; readonly property bool open: shell.snapOpen; width: 372; height: 176
    Component.onCompleted: { Surface.layer(w, "kera-snap", 3, 1 | 4, -1, 0); ready = true; if (open) openChanged() }
    property bool ready: false
    onOpenChanged: if (ready) { if (open) { const g = Surface.activeGeometry(); if (g.width < 1) { shell.closeAll(); return } Surface.margins(w, Math.max(6, Math.min(Screen.width - width - 6, g.x - screen.virtualX + 20)), Math.max(6, g.y - screen.virtualY + 38), 0, 0); visible = true; inn.restart(); bye.interval = 2600; bye.restart() } else visible = false }
    function go(n) { w.shell.closeAll(); Surface.windowAction(n) }
    Timer { id: bye; interval: 2600; onTriggered: w.shell.closeAll() }
    ParallelAnimation { id: inn; Anim { target: card; property: "scale"; from: 0.8; to: 1; kind: "fast" } NumberAnimation { target: card; property: "opacity"; from: 0.3; to: 1; duration: 120 } }
    Glass { id: card; x: 6; y: 6; width: 360; height: 164; radius: 26; transformOrigin: Item.TopLeft
        HoverHandler { onHoveredChanged: if (hovered) bye.stop(); else { bye.interval = 500; bye.restart() } }
        Txt { x: 20; y: 12; text: "Place this window"; font.pixelSize: 13; font.weight: Font.DemiBold }
        component Zone: Rectangle { id: z; property string act; property string tip; color: za.containsMouse ? Theme.primary : Theme.dark ? "#4dffffff" : "#40382018"; radius: 7; Behavior on color { ColorAnimation { duration: 110 } } Accessible.role: Accessible.Button; Accessible.name: tip; MouseArea { id: za; anchors.fill: parent; hoverEnabled: true; onClicked: w.go(z.act) } }
        Row { x: 18; y: 42; spacing: 12
            Item { width: 100; height: 104; Rectangle { anchors.fill: parent; radius: 14; color: Theme.glassFill } Zone { x: 7; y: 7; width: 41; height: 90; act: "Window Quick Tile Left"; tip: "Left half" } Zone { x: 52; y: 7; width: 41; height: 90; act: "Window Quick Tile Right"; tip: "Right half" } }
            Item { width: 100; height: 104; Rectangle { anchors.fill: parent; radius: 14; color: Theme.glassFill } Zone { x: 7; y: 7; width: 41; height: 43; act: "Window Quick Tile Top Left"; tip: "Top left" } Zone { x: 52; y: 7; width: 41; height: 43; act: "Window Quick Tile Top Right"; tip: "Top right" } Zone { x: 7; y: 54; width: 41; height: 43; act: "Window Quick Tile Bottom Left"; tip: "Bottom left" } Zone { x: 52; y: 54; width: 41; height: 43; act: "Window Quick Tile Bottom Right"; tip: "Bottom right" } }
            Item { width: 100; height: 104; Rectangle { anchors.fill: parent; radius: 14; color: Theme.glassFill } Zone { x: 7; y: 7; width: 86; height: 43; act: "Window Quick Tile Top"; tip: "Top half" } Zone { x: 7; y: 54; width: 86; height: 43; act: "Window Quick Tile Bottom"; tip: "Bottom half" } } } } }
