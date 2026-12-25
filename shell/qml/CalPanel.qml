import QtQuick
import QtQuick.Window
GlassWindow { id: w; property var shell; readonly property bool open: shell.calOpen; property date month: new Date(); property date today: new Date()
    width: Screen.width; height: Screen.height - Theme.barH
    Component.onCompleted: { Surface.layer(w, "kera-calendar", 2, 15, 0, 2); ready = true; if (open) openChanged() }
    property bool ready: false;
    // Grows out of its button in the taskbar. The glass is there all the way, only what is on it fades.
    property real g: 1; property real show: 1; function prep() { g = 0.04; show = 0 }
    ParallelAnimation { id: inn; NumberAnimation { target: w; property: "g"; to: 1; duration: Math.round(500 * Theme.speed); easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.spatial } SequentialAnimation { PauseAnimation { duration: Math.round(60 * Theme.speed) } NumberAnimation { target: w; property: "show"; to: 1; duration: Math.round(280 * Theme.speed); easing.type: Easing.OutCubic } } }
    SequentialAnimation { id: out; ParallelAnimation { NumberAnimation { target: w; property: "show"; to: 0; duration: Math.round(120 * Theme.speed) } NumberAnimation { target: w; property: "g"; to: 0.04; duration: Math.round(250 * Theme.speed); easing.type: Easing.InOutCubic } } ScriptAction { script: w.visible = false } }
    onOpenChanged: if (ready) { if (open) { today = new Date(); month = new Date(today.getFullYear(), today.getMonth(), 1); out.stop(); reveal(prep, inn) } else { inn.stop(); conceal(out) } }
    MouseArea { anchors.fill: parent; onClicked: w.shell.closeAll() }
    Column { id: col; transform: Scale { origin.x: (w.shell.calX || w.width - 60) - col.x; origin.y: col.height + 24; xScale: w.g; yScale: w.g } width: 380; spacing: 8; x: parent.width - width - 10; y: parent.height - height - 6; focus: true; Keys.onEscapePressed: w.shell.closeAll()
        Glass { width: 380; radius: 30; height: Math.min(w.height - 400, w.shell.notes.length ? 64 + nl.contentHeight : 92)
            MouseArea { anchors.fill: parent }
            Txt { x: 24; y: 14; height: 36; text: "Notifications"; font.weight: Font.Bold; font.pixelSize: 16 }
            Btn { visible: w.shell.notes.length > 0; anchors.right: parent.right; anchors.rightMargin: 16; y: 14; height: 34; kind: "tonal"; text: "Clear"; onClicked: { for (const n of w.shell.notes) Notify.dismissed(n.id); w.shell.notes = [] } }
            Txt { visible: !w.shell.notes.length; x: 24; y: 48; text: "You’re all caught up"; color: Theme.dim }
            ListView { id: nl; x: 12; y: 56; width: parent.width - 24; height: parent.height - 64; clip: true; spacing: 4; model: w.shell.notes
                delegate: Rectangle { required property var modelData; width: nl.width; height: nc.height + 24; radius: 18; color: Theme.glassFill
                    AppIcon { x: 12; y: 12; size: 34; icon: modelData.icon || "application-x-executable" }
                    Column { id: nc; x: 56; y: 12; width: parent.width - 100; Txt { width: parent.width; text: modelData.title; font.weight: Font.DemiBold } Txt { width: parent.width; text: String(modelData.body).replace(/<[^>]*>/g, ""); wrapMode: Text.Wrap; maximumLineCount: 3; font.pixelSize: 13; color: Theme.dim } }
                    IconBtn { anchors.right: parent.right; anchors.rightMargin: 6; y: 6; size: 30; icon: "close"; tip: "Dismiss"; onClicked: { Notify.dismissed(modelData.id); w.shell.dropNote(modelData.id) } } } } }
        Glass { width: 380; height: 372; radius: 34
            MouseArea { anchors.fill: parent; onWheel: e => w.month = new Date(w.month.getFullYear(), w.month.getMonth() + (e.angleDelta.y > 0 ? -1 : 1), 1) }
            Txt { x: 24; y: 18; height: 40; text: w.month.toLocaleDateString(Qt.locale(), "MMMM yyyy"); font.pixelSize: 18; font.weight: Font.Bold }
            Row { anchors.right: parent.right; anchors.rightMargin: 14; y: 18; IconBtn { icon: "chevron_left"; tip: "Previous month"; onClicked: w.month = new Date(w.month.getFullYear(), w.month.getMonth() - 1, 1) } IconBtn { icon: "chevron_right"; tip: "Next month"; onClicked: w.month = new Date(w.month.getFullYear(), w.month.getMonth() + 1, 1) } }
            Grid { x: 15; y: 66; columns: 7
                Repeater { model: 7; Txt { required property int index; width: 50; height: 34; horizontalAlignment: Text.AlignHCenter; text: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"][index]; color: Theme.dim; font.pixelSize: 12; font.weight: Font.DemiBold } }
                Repeater { model: 42; Rectangle { required property int index; readonly property date d: new Date(w.month.getFullYear(), w.month.getMonth(), 1 - (w.month.getDay() + 6) % 7 + index); readonly property bool now: d.toDateString() === w.today.toDateString(); width: 50; height: 43; color: "transparent"
                    Rectangle { anchors.centerIn: parent; width: 38; height: 38; radius: 19; color: parent.now ? Theme.primary : "transparent" } Txt { anchors.centerIn: parent; text: parent.d.getDate(); color: parent.now ? Theme.inkPrimary : Theme.text; opacity: parent.d.getMonth() === w.month.getMonth() ? 1 : 0.35; font.weight: parent.now ? Font.Bold : Font.Normal } } } } } } }
