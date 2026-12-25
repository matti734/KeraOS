import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
// Clipboard history (Super + V). Kept in memory only and gone when you sign out.
GlassWindow { id: w; property var shell; readonly property bool open: shell.clipOpen; property var items: []; property int cur: 0
    width: 420; height: 560
    Component.onCompleted: { Surface.layer(w, "kera-clip", 3, 2 | (Theme.ember ? 0 : 8), 0, 1); Surface.margins(w, 0, 0, 0, 0); ready = true; if (open) openChanged() }
    property bool ready: false
    onOpenChanged: if (ready) { if (open) { load(); out.stop(); reveal(() => { w.g = 0.05; w.show = 0 }, inn); keys.forceActiveFocus() } else { inn.stop(); conceal(out) } }
    function load() { cur = 0; Sys.run(["/usr/lib/keraos/clip", "list"], o => items = o.split("\n").filter(x => x).map(l => { const i = l.indexOf("\t"), t = l.slice(i + 1), m = t.match(/^\[\[ ?binary data (.*?) ?\]\]$/); return { id: l.slice(0, i), text: m ? "Picture" : t.trim(), pic: !!m, sub: m ? m[1] : "" } })) }
    function use(i) { const it = items[i]; if (!it) return; Sys.run(["/usr/lib/keraos/clip", "use", it.id], () => {}); w.shell.closeAll() }
    // Grows out of the bottom corner. The glass is there all the way, only what is on it fades.
    property real g: 1; property real show: 1
    ParallelAnimation { id: inn; NumberAnimation { target: w; property: "g"; to: 1; duration: Math.round(500 * Theme.speed); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spatial } SequentialAnimation { PauseAnimation { duration: Math.round(60 * Theme.speed) } NumberAnimation { target: w; property: "show"; to: 1; duration: Math.round(280 * Theme.speed); easing.type: Easing.OutCubic } } }
    SequentialAnimation { id: out; ParallelAnimation { NumberAnimation { target: w; property: "show"; to: 0; duration: Math.round(120 * Theme.speed) } NumberAnimation { target: w; property: "g"; to: 0.04; duration: Math.round(250 * Theme.speed); easing.type: Easing.InOutCubic } } ScriptAction { script: w.visible = false } }
    onActiveChanged: if (!active && open && !inn.running) w.shell.closeAll()
    Glass { id: card; scale: w.g; transformOrigin: Theme.ember ? Item.Bottom : Item.BottomRight; x: 10; width: 400; height: 540; y: parent.height - height - 6; radius: 34
        Item { id: keys; opacity: w.show; focus: true; anchors.fill: parent
            Keys.onEscapePressed: w.shell.closeAll(); Keys.onDownPressed: w.cur = Math.min(w.items.length - 1, w.cur + 1); Keys.onUpPressed: w.cur = Math.max(0, w.cur - 1); Keys.onReturnPressed: w.use(w.cur)
            Txt { x: 24; y: 18; height: 36; text: "Clipboard"; font.pixelSize: 18; font.weight: Font.Bold }
            Btn { visible: w.items.length > 0; anchors.right: parent.right; anchors.rightMargin: 18; y: 18; height: 36; kind: "tonal"; text: "Clear all"; onClicked: Sys.run(["/usr/lib/keraos/clip", "wipe"], () => w.items = []) }
            Column { visible: !w.items.length; anchors.centerIn: parent; spacing: 8; Sym { anchors.horizontalCenter: parent.horizontalCenter; name: "content_paste"; size: 48; color: Theme.dim } Txt { anchors.horizontalCenter: parent.horizontalCenter; text: "Things you copy show up here"; color: Theme.dim } }
            ListView { id: lv; x: 14; y: 66; width: parent.width - 28; height: parent.height - 80; clip: true; spacing: 5; model: w.items; currentIndex: w.cur; ScrollBar.vertical: ScrollBar {}
                delegate: Rectangle { id: d; required property var modelData; required property int index; property string pic; width: lv.width; height: modelData.pic ? 120 : Math.min(92, tx.implicitHeight + 28); radius: 20; color: index === w.cur || ma.containsMouse ? Theme.primaryC : Theme.glassFill; Behavior on color { ColorAnimation { duration: 120 } }
                    Component.onCompleted: if (modelData.pic) Sys.run(["/usr/lib/keraos/clip", "pic", modelData.id], o => d.pic = o.trim())
                    Txt { id: tx; visible: !d.modelData.pic; x: 18; y: 14; width: parent.width - 36; height: parent.height - 28; verticalAlignment: Text.AlignTop; text: d.modelData.text; wrapMode: Text.WrapAnywhere; maximumLineCount: 3; color: d.index === w.cur || ma.containsMouse ? Theme.inkPrimaryC : Theme.text }
                    Image { visible: d.modelData.pic; anchors.fill: parent; anchors.margins: 10; fillMode: Image.PreserveAspectFit; horizontalAlignment: Image.AlignLeft; asynchronous: true; sourceSize.height: 200; source: d.pic ? "file://" + d.pic : "" }
                    Txt { visible: d.modelData.pic; anchors.right: parent.right; anchors.rightMargin: 16; y: 12; text: d.modelData.sub.replace(/^[\d.]+ \w+ /, ""); font.pixelSize: 12; color: Theme.dim }
                    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: w.use(d.index) } } } } } }
