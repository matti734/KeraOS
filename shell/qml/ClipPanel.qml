import QtQuick
import QtQuick.Window
import QtQuick.Controls.Basic
// Clipboard history (Super + V). Kept in memory only and gone when you sign out.
GlassWindow { id: w; property var shell; readonly property bool open: shell.clipOpen; property var items: []; property int cur: 0
    width: 420; height: 560
    Component.onCompleted: { Surface.layer(w, "kera-clip", 3, 2 | (Theme.ember ? 0 : 8), 0, 1); Surface.margins(w, 0, 0, 0, 0); ready = true; if (open) openChanged() }
    property bool ready: false
    onOpenChanged: if (ready) { if (open) { load(); out.stop(); reveal(() => { card.ty = 220; card.opacity = 0 }, inn); keys.forceActiveFocus() } else { inn.stop(); conceal(out) } }
    function load() { cur = 0; Sys.run(["/usr/lib/keraos/clip", "list"], o => items = o.split("\n").filter(x => x).map(l => { const i = l.indexOf("\t"), t = l.slice(i + 1), m = t.match(/^\[\[ ?binary data (.*?) ?\]\]$/); return { id: l.slice(0, i), text: m ? "Picture" : t.trim(), pic: !!m, sub: m ? m[1] : "" } })) }
    function use(i) { const it = items[i]; if (!it) return; Sys.run(["/usr/lib/keraos/clip", "use", it.id], () => {}); w.shell.closeAll() }
    ParallelAnimation { id: inn; Anim { target: card; property: "ty"; to: 0 } NumberAnimation { target: card; property: "opacity"; to: 1; duration: 160 } }
    SequentialAnimation { id: out; ParallelAnimation { Anim { target: card; property: "ty"; to: 160; kind: "exit" } NumberAnimation { target: card; property: "opacity"; to: 0; duration: 160 } } ScriptAction { script: w.visible = false } }
    onActiveChanged: if (!active && open && !inn.running) w.shell.closeAll()
    Glass { id: card; property real ty: 0; x: 10; width: 400; height: 540; y: parent.height - height - 6 + ty; radius: 34
        Item { id: keys; focus: true; anchors.fill: parent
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
