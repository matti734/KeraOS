import QtQuick
import QtQuick.Window
// Shown after signing in while a finished KeraOS exists and this one is still a test version. It only recommends:
// "I will do that manually" ends it for good, and nothing is installed unless the person starts it.
GlassWindow { id: w; property var shell; property var info: ({}); width: Screen.width; height: Screen.height
    property real g: 1; property real show: 1
    Component.onCompleted: { Surface.layer(w, "kera-stable", 3, 15, -1, 2); reveal(() => { w.g = 0.1; w.show = 0 }, inn) }
    ParallelAnimation { id: inn; Anim { target: w; property: "g"; to: 1; kind: "slow" } NumberAnimation { target: w; property: "show"; to: 1; duration: Math.round(320 * Theme.speed); easing.type: Easing.OutCubic } }
    SequentialAnimation { id: out; ParallelAnimation { NumberAnimation { target: w; property: "show"; to: 0; duration: Math.round(120 * Theme.speed) } NumberAnimation { target: w; property: "g"; to: 0.1; duration: Math.round(220 * Theme.speed); easing.type: Easing.InOutCubic } } ScriptAction { script: { w.visible = false; w.shell.stableInfo = null } } }
    function done() { conceal(out) }
    Rectangle { anchors.fill: parent; color: "#70000000"; opacity: w.show; MouseArea { anchors.fill: parent; hoverEnabled: true } }
    Glass { id: card; anchors.centerIn: parent; width: Math.min(480, parent.width - 32); height: col.height + 60; radius: 38; scale: w.g; focus: true; Keys.onEscapePressed: w.done()
        Column { id: col; opacity: w.show; x: 32; y: 30; width: parent.width - 64; spacing: 14
            Logo { anchors.horizontalCenter: parent.horizontalCenter; size: 74; forDark: Theme.dark }
            Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; font.pixelSize: 25; font.weight: Font.Bold; text: (w.info.label || "KeraOS 2") + " is finished" }
            Txt { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.Wrap; color: Theme.dim; font.pixelSize: 15; text: "You’re using a test version. We recommend moving to the stable one: it’s the one we tested the most. Your files and apps stay, and you can go back." }
            Item { width: 1; height: 4 }
            Btn { width: parent.width; height: 50; text: "Show me the update"; onClicked: { w.done(); w.shell.settings("updates") } }
            Btn { width: parent.width; height: 46; kind: "tonal"; text: "Remind me next time"; onClicked: w.done() }
            Btn { width: parent.width; height: 46; kind: "text"; text: "I will do that manually"; onClicked: { Sys.setPref("stableManual", true); w.done() } } } } }
